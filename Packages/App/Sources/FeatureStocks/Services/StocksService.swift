//
//  StocksService.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/6/26.
//

import Foundation
import MarketUI
import MassiveAPI
import MassiveClient
import MassiveShared
import Utils

/// The Stocks feature's view of the network layer.
nonisolated public protocol StocksServiceProtocol: Sendable {
    /// Quotes for several tickers, keyed by ticker. Tickers without data are omitted.
    func quotes(for tickers: [String]) async throws -> [String: StockQuote]
    func quote(for ticker: String) async throws -> StockQuote
    /// Daily bars covering the last `days` calendar days, oldest first.
    func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar]
}

/// Live implementation backed by the Massive REST API.
nonisolated public struct LiveStocksService: StocksServiceProtocol {
    private let client: any HTTPClient
    private let now: @Sendable () -> Date
    private let snapshots = SnapshotAvailability()

    public init(client: any HTTPClient, now: @escaping @Sendable () -> Date = { Date() }) {
        self.client = client
        self.now = now
    }

    /// Weekdays to try when looking for the last two sessions with end-of-day data.
    /// Covers a holiday plus today's summary not being published yet.
    static let maxSessionLookback = 5

    public func quotes(for tickers: [String]) async throws -> [String: StockQuote] {
        guard !tickers.isEmpty else { return [:] }
        if snapshots.isAvailable {
            do {
                let response = try await client.send(StocksAPI.snapshots(tickers: tickers))
                let quotes = response.tickers.compactMap(Self.quote(from:))
                return Dictionary(quotes.map { ($0.ticker, $0) }, uniquingKeysWith: { first, _ in first })
            } catch NetworkError.forbidden {
                // Snapshots need a paid plan; use end-of-day data, which every plan includes.
                snapshots.markUnavailable()
            } catch let error as NetworkError where error.isTemporary {
                // Rate limited or offline with no saved snapshot: saved end-of-day data may still exist.
            }
        }
        return try await endOfDayQuotes(for: tickers)
    }

    /// Builds quotes from the market-wide daily summaries of the last two sessions:
    /// one request per session regardless of watchlist size.
    private func endOfDayQuotes(for tickers: [String]) async throws -> [String: StockQuote] {
        let wanted = Set(tickers)
        var sessions: [[String: AggregateBarResponse]] = []
        var lastTemporaryError: NetworkError?
        for day in TradingCalendar.recentSessionDays(before: now(), count: Self.maxSessionLookback) {
            let bars: [AggregateBarResponse]
            do {
                bars = try await client.send(StocksAPI.groupedDaily(date: day)).results
            } catch let error as NetworkError where error.isTemporary {
                // Couldn't fetch this day and nothing was saved for it; an older saved day may do.
                lastTemporaryError = error
                continue
            }
            // Empty on market holidays.
            guard !bars.isEmpty else { continue }
            let matching = bars.compactMap { bar in
                bar.ticker.flatMap { wanted.contains($0) ? ($0, bar) : nil }
            }
            sessions.append(Dictionary(matching, uniquingKeysWith: { first, _ in first }))
            if sessions.count == 2 { break }
        }
        guard let latest = sessions.first else {
            if let lastTemporaryError { throw lastTemporaryError }
            return [:]
        }
        let previous = sessions.dropFirst().first ?? [:]

        return latest.reduce(into: [:]) { quotes, entry in
            let (ticker, bar) = entry
            let previousClose = previous[ticker]?.close
            quotes[ticker] = StockQuote(
                ticker: ticker,
                price: bar.close,
                changePercent: previousClose.flatMap { $0 == 0 ? nil : (bar.close - $0) / $0 * 100 },
                open: bar.open,
                high: bar.high,
                low: bar.low,
                volume: bar.volume,
                previousClose: previousClose,
                isPreviousClose: true
            )
        }
    }

    public func quote(for ticker: String) async throws -> StockQuote {
        if snapshots.isAvailable {
            do {
                let response = try await client.send(StocksAPI.snapshot(ticker: ticker))
                if let quote = Self.quote(from: response.ticker) { return quote }
            } catch NetworkError.forbidden {
                // Snapshots need a paid plan; use the previous close, which every plan includes.
                snapshots.markUnavailable()
            } catch let error as NetworkError where error.isTemporary {
                // Rate limited or offline with no saved snapshot: saved daily bars may still exist.
            }
        }
        return try await previousCloseQuote(for: ticker)
    }

    public func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] {
        let end = now()
        let start = DateUtils.date(byAddingDays: -days, to: end)
        let response = try await client.send(StocksAPI.dailyBars(ticker: ticker, from: start, to: end))
        return response.results.map(Self.bar(from:))
    }

    /// The last session's close and its change versus the session before, matching the
    /// watchlist's end-of-day quotes. Ten calendar days always span at least two sessions.
    private func previousCloseQuote(for ticker: String) async throws -> StockQuote {
        let bars = try await dailyBars(for: ticker, days: 10)
        guard let bar = bars.last else { throw NetworkError.http(statusCode: 404) }
        let previousClose = bars.dropLast().last?.close
        return StockQuote(
            ticker: ticker,
            price: bar.close,
            changePercent: previousClose.flatMap { $0 == 0 ? nil : (bar.close - $0) / $0 * 100 },
            open: bar.open,
            high: bar.high,
            low: bar.low,
            volume: bar.volume,
            previousClose: previousClose,
            isPreviousClose: true
        )
    }

    /// Maps a snapshot to a quote. Outside market hours `day` values are zero, so prefer
    /// the last trade price, then today's close, then the previous day's close.
    static func quote(from snapshot: TickerSnapshotResponse) -> StockQuote? {
        let candidates = [snapshot.lastTrade?.price, snapshot.day?.close, snapshot.prevDay?.close]
        guard let price = candidates.compactMap({ $0 }).first(where: { $0 > 0 }) else { return nil }
        let nonZero: (Double?) -> Double? = { value in value.flatMap { $0 > 0 ? $0 : nil } }
        return StockQuote(
            ticker: snapshot.ticker,
            price: price,
            changePercent: snapshot.todaysChangePerc,
            open: nonZero(snapshot.day?.open),
            high: nonZero(snapshot.day?.high),
            low: nonZero(snapshot.day?.low),
            volume: nonZero(snapshot.day?.volume),
            previousClose: nonZero(snapshot.prevDay?.close),
            isPreviousClose: false
        )
    }

    static func bar(from dto: AggregateBarResponse) -> PriceBar {
        PriceBar(
            date: DateUtils.date(fromEpochMilliseconds: dto.timestamp),
            open: dto.open,
            high: dto.high,
            low: dto.low,
            close: dto.close,
            volume: dto.volume
        )
    }
}

/// Canned data for previews and tests.
nonisolated public struct MockStocksService: StocksServiceProtocol {
    public var quoteResult: Result<StockQuote, any Error>
    public var barsResult: Result<[PriceBar], any Error>

    public init(
        quoteResult: Result<StockQuote, any Error> = .success(.sample),
        barsResult: Result<[PriceBar], any Error> = .success(PriceBar.samples)
    ) {
        self.quoteResult = quoteResult
        self.barsResult = barsResult
    }

    public func quotes(for tickers: [String]) async throws -> [String: StockQuote] {
        // Fail the batch the same way the single quote is configured to fail.
        _ = try quoteResult.get()
        return Dictionary(uniqueKeysWithValues: tickers.map { ($0, StockQuote.sample(for: $0)) })
    }

    public func quote(for ticker: String) async throws -> StockQuote { try quoteResult.get() }
    public func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] { try barsResult.get() }
}

nonisolated extension StockQuote {
    public static let sample = StockQuote(
        ticker: "AAPL", price: 231.42, changePercent: 1.18, open: 228.9, high: 232.1,
        low: 228.4, volume: 48_120_000, previousClose: 228.72, isPreviousClose: false
    )

    /// A deterministic sample quote for any ticker, alternating gains and losses.
    public static func sample(for ticker: String) -> StockQuote {
        let seed = ticker.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let price = Double(seed % 400) + 50.25
        let change = Double(seed % 7) * 0.37 * (seed.isMultiple(of: 2) ? 1 : -1)
        return StockQuote(
            ticker: ticker, price: price, changePercent: change, open: price * 0.99, high: price * 1.01,
            low: price * 0.98, volume: Double(seed) * 100_000, previousClose: price / (1 + change / 100),
            isPreviousClose: false
        )
    }
}

nonisolated extension PriceBar {
    public static let samples: [PriceBar] = (0..<10).map { offset in
        let close = 220 + Double(offset) * 1.2
        return PriceBar(
            date: Date(timeIntervalSince1970: 1_765_000_000 + Double(offset) * 86_400),
            open: close - 1, high: close + 1.5, low: close - 2, close: close, volume: 40_000_000
        )
    }
}
