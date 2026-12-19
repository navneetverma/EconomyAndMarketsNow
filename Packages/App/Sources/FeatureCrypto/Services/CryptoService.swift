//
//  CryptoService.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import MarketUI
import MassiveAPI
import MassiveClient
import MassiveShared
import Utils

/// The Crypto feature's view of the network layer.
nonisolated public protocol CryptoServiceProtocol: Sendable {
    /// Quotes for several pairs, keyed by Massive ticker (e.g. "X:BTCUSD"). Pairs without data are omitted.
    func quotes(for tickers: [String]) async throws -> [String: CryptoQuote]
    func quote(for ticker: String) async throws -> CryptoQuote
    /// Daily bars covering the last `days` calendar days, oldest first.
    func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar]
}

/// Live implementation backed by the Massive REST API.
nonisolated public struct LiveCryptoService: CryptoServiceProtocol {
    /// UTC days to try when looking for the last two days with end-of-day data.
    static let maxDayLookback = 4

    private let client: any HTTPClient
    private let now: @Sendable () -> Date
    private let snapshots = SnapshotAvailability()

    public init(client: any HTTPClient, now: @escaping @Sendable () -> Date = { Date() }) {
        self.client = client
        self.now = now
    }

    public func quotes(for tickers: [String]) async throws -> [String: CryptoQuote] {
        guard !tickers.isEmpty else { return [:] }
        if snapshots.isAvailable {
            do {
                let response = try await client.send(CryptoAPI.snapshots(tickers: tickers))
                let quotes = response.tickers.compactMap(Self.quote(from:))
                return Dictionary(quotes.map { ($0.ticker, $0) }, uniquingKeysWith: { first, _ in first })
            } catch NetworkError.forbidden {
                // Snapshots need a Currencies Starter plan; use end-of-day data.
                snapshots.markUnavailable()
            } catch let error as NetworkError where error.isTemporary {
                // Rate limited or offline with no saved snapshot: saved end-of-day data may still exist.
            }
        }
        return try await endOfDayQuotes(for: tickers)
    }

    public func quote(for ticker: String) async throws -> CryptoQuote {
        if snapshots.isAvailable {
            do {
                let response = try await client.send(CryptoAPI.snapshot(ticker: ticker))
                if let quote = Self.quote(from: response.ticker) { return quote }
            } catch NetworkError.forbidden {
                // Use daily bars, which every Currencies plan includes.
                snapshots.markUnavailable()
            } catch let error as NetworkError where error.isTemporary {
                // Rate limited or offline with no saved snapshot: saved daily bars may still exist.
            }
        }
        return try await endOfDayQuote(for: ticker)
    }

    public func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] {
        let end = now()
        let start = DateUtils.date(byAddingDays: -days, to: end)
        let response = try await client.send(CryptoAPI.dailyBars(ticker: ticker, from: start, to: end))
        return response.results.map { bar in
            PriceBar(
                date: DateUtils.date(fromEpochMilliseconds: bar.timestamp),
                open: bar.open,
                high: bar.high,
                low: bar.low,
                close: bar.close,
                volume: bar.volume
            )
        }
    }

    /// Crypto trades every day, so candidates are simply the previous UTC days, newest first.
    /// Today is skipped: its summary isn't complete until the day ends.
    static func recentDays(before now: Date, count: Int) -> [Date] {
        guard let today = DateUtils.date(fromDayString: DateUtils.dayString(from: now)) else { return [] }
        return (1...max(count, 1)).map { DateUtils.date(byAddingDays: -$0, to: today) }
    }

    /// Builds quotes from the market-wide daily summaries of the last two days:
    /// one request per day regardless of watchlist size.
    private func endOfDayQuotes(for tickers: [String]) async throws -> [String: CryptoQuote] {
        let wanted = Set(tickers)
        var days: [[String: AggregateBarResponse]] = []
        var lastTemporaryError: NetworkError?
        for day in Self.recentDays(before: now(), count: Self.maxDayLookback) {
            let bars: [AggregateBarResponse]
            do {
                bars = try await client.send(CryptoAPI.groupedDaily(date: day)).results
            } catch let error as NetworkError where error.isTemporary {
                // Couldn't fetch this day and nothing was saved for it; an older saved day may do.
                lastTemporaryError = error
                continue
            }
            // Empty if the day's summary hasn't been published yet.
            guard !bars.isEmpty else { continue }
            let matching = bars.compactMap { bar in
                bar.ticker.flatMap { wanted.contains($0) ? ($0, bar) : nil }
            }
            days.append(Dictionary(matching, uniquingKeysWith: { first, _ in first }))
            if days.count == 2 { break }
        }
        guard let latest = days.first else {
            if let lastTemporaryError { throw lastTemporaryError }
            return [:]
        }
        let previous = days.dropFirst().first ?? [:]

        return latest.reduce(into: [:]) { quotes, entry in
            let (ticker, bar) = entry
            quotes[ticker] = Self.endOfDayQuote(ticker: ticker, bar: bar, previousClose: previous[ticker]?.close)
        }
    }

    /// The last day's close and its change versus the day before, matching the watchlist.
    private func endOfDayQuote(for ticker: String) async throws -> CryptoQuote {
        let bars = try await dailyBars(for: ticker, days: 7)
        guard let bar = bars.last else { throw NetworkError.http(statusCode: 404) }
        return CryptoQuote(
            ticker: ticker,
            price: bar.close,
            changePercent: Self.percentChange(from: bars.dropLast().last?.close, to: bar.close),
            open: bar.open,
            high: bar.high,
            low: bar.low,
            volume: bar.volume,
            previousClose: bars.dropLast().last?.close,
            isEndOfDay: true
        )
    }

    private static func endOfDayQuote(ticker: String, bar: AggregateBarResponse, previousClose: Double?) -> CryptoQuote {
        CryptoQuote(
            ticker: ticker,
            price: bar.close,
            changePercent: percentChange(from: previousClose, to: bar.close),
            open: bar.open,
            high: bar.high,
            low: bar.low,
            volume: bar.volume,
            previousClose: previousClose,
            isEndOfDay: true
        )
    }

    private static func percentChange(from previous: Double?, to current: Double) -> Double? {
        guard let previous, previous != 0 else { return nil }
        return (current - previous) / previous * 100
    }

    /// Maps a snapshot to a quote, preferring the last trade, then today's close, then yesterday's.
    static func quote(from snapshot: TickerSnapshotResponse) -> CryptoQuote? {
        let candidates = [snapshot.lastTrade?.price, snapshot.day?.close, snapshot.prevDay?.close]
        guard let price = candidates.compactMap({ $0 }).first(where: { $0 > 0 }) else { return nil }
        let nonZero: (Double?) -> Double? = { value in value.flatMap { $0 > 0 ? $0 : nil } }
        return CryptoQuote(
            ticker: snapshot.ticker,
            price: price,
            changePercent: snapshot.todaysChangePerc,
            open: nonZero(snapshot.day?.open),
            high: nonZero(snapshot.day?.high),
            low: nonZero(snapshot.day?.low),
            volume: nonZero(snapshot.day?.volume),
            previousClose: nonZero(snapshot.prevDay?.close),
            isEndOfDay: false
        )
    }
}

/// Canned data for previews and tests.
nonisolated public struct MockCryptoService: CryptoServiceProtocol {
    public var error: (any Error)?

    public init(error: (any Error)? = nil) {
        self.error = error
    }

    public func quotes(for tickers: [String]) async throws -> [String: CryptoQuote] {
        if let error { throw error }
        return Dictionary(uniqueKeysWithValues: tickers.map { ($0, CryptoQuote.sample(for: $0)) })
    }

    public func quote(for ticker: String) async throws -> CryptoQuote {
        if let error { throw error }
        return .sample(for: ticker)
    }

    public func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] {
        if let error { throw error }
        return CryptoQuote.sampleBars(for: ticker)
    }
}

nonisolated extension CryptoQuote {
    /// Representative prices so previews look realistic across very different price ranges.
    private static let samplePrices: [String: Double] = [
        "X:BTCUSD": 87_412.35, "X:ETHUSD": 2_941.18, "X:SOLUSD": 127.44, "X:XRPUSD": 1.92,
        "X:DOGEUSD": 0.1298, "X:ADAUSD": 0.3811, "X:AVAXUSD": 12.07, "X:LINKUSD": 12.86,
        "X:LTCUSD": 77.31, "X:DOTUSD": 1.79, "X:BCHUSD": 552.6, "X:XLMUSD": 0.2234
    ]

    /// A deterministic sample quote for any ticker, alternating gains and losses.
    public static func sample(for ticker: String) -> CryptoQuote {
        let seed = ticker.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        let price = samplePrices[ticker] ?? Double(seed % 90) + 0.5
        let change = Double(seed % 9) * 0.61 * (seed.isMultiple(of: 2) ? 1 : -1)
        return CryptoQuote(
            ticker: ticker, price: price, changePercent: change, open: price * 0.99, high: price * 1.02,
            low: price * 0.97, volume: Double(seed) * 1_000, previousClose: price / (1 + change / 100),
            isEndOfDay: false
        )
    }

    /// Ten sample daily bars ending at the sample price, oldest first.
    public static func sampleBars(for ticker: String) -> [PriceBar] {
        let price = sample(for: ticker).price
        return (0..<10).map { offset in
            let close = price * (0.94 + Double(offset) * 0.0067)
            return PriceBar(
                date: Date(timeIntervalSince1970: 1_765_065_600 + Double(offset) * 86_400),
                open: close * 0.995, high: close * 1.01, low: close * 0.985, close: close, volume: 50_000
            )
        }
    }
}
