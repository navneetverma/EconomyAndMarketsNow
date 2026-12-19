//
//  StocksTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/11/26.
//

import Foundation
import Testing
@testable import FeatureStocks
import MarketUI
import MassiveAPI
import MassiveClient
import MassiveShared
import Shared
import Utils

/// An `HTTPClient` that answers each request path with a canned result.
nonisolated final class StubHTTPClient: HTTPClient, @unchecked Sendable {
    private let responses: [String: Result<Data, NetworkError>]
    private let lock = NSLock()
    private var _requestedPaths: [String] = []

    init(_ responses: [String: Result<Data, NetworkError>]) {
        self.responses = responses
    }

    var requestedPaths: [String] {
        lock.withLock { _requestedPaths }
    }

    func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        lock.withLock { _requestedPaths.append(endpoint.path) }
        guard let result = responses[endpoint.path] else { throw NetworkError.http(statusCode: 404) }
        return try JSONDecoder().decode(Response.self, from: result.get())
    }
}

/// Builds a UTC date from components, for readable fixtures.
private func utcDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

private func dayStrings(_ dates: [Date]) -> [String] {
    dates.map(DateUtils.dayString(from:))
}

struct TradingCalendarTests {
    @Test func beforeCloseStartsYesterday() {
        // Wednesday 10:00 in New York.
        let days = TradingCalendar.recentSessionDays(before: utcDate(2025, 12, 17, hour: 15), count: 3)
        #expect(dayStrings(days) == ["2025-12-16", "2025-12-15", "2025-12-12"])
    }

    @Test func afterSummaryIsReadyIncludesToday() {
        // Wednesday 18:00 in New York.
        let days = TradingCalendar.recentSessionDays(before: utcDate(2025, 12, 17, hour: 23), count: 2)
        #expect(dayStrings(days) == ["2025-12-17", "2025-12-16"])
    }

    @Test func mondayMorningSkipsWeekend() {
        // Monday 09:00 in New York.
        let days = TradingCalendar.recentSessionDays(before: utcDate(2025, 12, 15, hour: 14), count: 2)
        #expect(dayStrings(days) == ["2025-12-12", "2025-12-11"])
    }

    @Test func lateEveningUTCStillUsesNewYorkDate() {
        // Saturday 01:00 UTC is still Friday 20:00 in New York.
        let days = TradingCalendar.recentSessionDays(before: utcDate(2025, 12, 13, hour: 1), count: 1)
        #expect(dayStrings(days) == ["2025-12-12"])
    }
}

struct StocksServiceTests {
    /// Wednesday 2025-12-17, 10:00 in New York.
    private let now = utcDate(2025, 12, 17, hour: 15)
    private let groupedPath = "/v2/aggs/grouped/locale/us/market/stocks/"
    private let snapshotsPath = "/v2/snapshot/locale/us/markets/stocks/tickers"

    private func grouped(_ bars: [(String, Double)]) -> Result<Data, NetworkError> {
        let results = bars.map { #"{"T":"\#($0.0)","o":\#($0.1),"h":\#($0.1),"l":\#($0.1),"c":\#($0.1),"v":1000,"t":1765800000000}"# }
        return .success(Data(#"{"status":"OK","results":[\#(results.joined(separator: ","))]}"#.utf8))
    }

    @Test func watchlistUsesSnapshotsWhenAvailable() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .success(Data(#"""
            {"status":"OK","tickers":[{"ticker":"AAPL","todaysChangePerc":0.5,"lastTrade":{"p":231.4},"prevDay":{"c":230.25}}]}
            """#.utf8))
        ])
        let quotes = try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL", "MSFT"])
        #expect(quotes["AAPL"]?.price == 231.4)
        #expect(quotes["MSFT"] == nil)
        #expect(client.requestedPaths == [snapshotsPath])
    }

    @Test func watchlistFallsBackToTwoDailySummaries() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-16": grouped([("AAPL", 110), ("MSFT", 400), ("XYZ", 5)]),
            groupedPath + "2025-12-15": grouped([("AAPL", 100), ("MSFT", 400)])
        ])
        let quotes = try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL", "MSFT", "NVDA"])

        #expect(quotes.keys.sorted() == ["AAPL", "MSFT"])
        #expect(quotes["AAPL"]?.price == 110)
        #expect(quotes["AAPL"]?.previousClose == 100)
        #expect(quotes["AAPL"]?.changePercent == 10)
        #expect(quotes["MSFT"]?.changePercent == 0)
        #expect(quotes["AAPL"]?.isPreviousClose == true)
        // One request per session, regardless of watchlist size.
        #expect(client.requestedPaths == [snapshotsPath, groupedPath + "2025-12-16", groupedPath + "2025-12-15"])
    }

    @Test func watchlistSkipsHolidays() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-16": .success(Data(#"{"status":"OK","resultsCount":0}"#.utf8)),
            groupedPath + "2025-12-15": grouped([("AAPL", 105)]),
            groupedPath + "2025-12-12": grouped([("AAPL", 100)])
        ])
        let quotes = try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL"])
        #expect(quotes["AAPL"]?.price == 105)
        #expect(quotes["AAPL"]?.changePercent == 5)
    }

    @Test func singleQuoteFallsBackToLastTwoDailyBars() async throws {
        let client = StubHTTPClient([
            "/v2/snapshot/locale/us/markets/stocks/tickers/AAPL": .failure(.forbidden),
            "/v2/aggs/ticker/AAPL/range/1/day/2025-12-07/2025-12-17": .success(Data(#"""
            {"status":"OK","results":[
              {"o":98,"h":101,"l":97,"c":100,"v":900,"t":1765515600000},
              {"o":101,"h":106,"l":100,"c":105,"v":1000,"t":1765774800000}
            ]}
            """#.utf8))
        ])
        let quote = try await LiveStocksService(client: client, now: { now }).quote(for: "AAPL")
        #expect(quote.price == 105)
        #expect(quote.previousClose == 100)
        // Change is measured against the previous close, matching the watchlist.
        #expect(quote.changePercent == 5)
        #expect(quote.isPreviousClose)
    }

    @Test func rateLimitedSnapshotFallsBackToEndOfDayData() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.rateLimited),
            groupedPath + "2025-12-16": grouped([("AAPL", 110)]),
            groupedPath + "2025-12-15": grouped([("AAPL", 100)])
        ])
        let quotes = try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL"])
        #expect(quotes["AAPL"]?.price == 110)
        #expect(quotes["AAPL"]?.changePercent == 10)
    }

    @Test func snapshotsAreNotRequestedAgainAfterForbidden() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-16": grouped([("AAPL", 110)]),
            groupedPath + "2025-12-15": grouped([("AAPL", 100)])
        ])
        let service = LiveStocksService(client: client, now: { now })
        _ = try await service.quotes(for: ["AAPL"])
        _ = try await service.quotes(for: ["AAPL"])
        #expect(client.requestedPaths.filter { $0 == snapshotsPath }.count == 1)
    }

    @Test func unavailableNewestDayUsesOlderDays() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-16": .failure(.rateLimited),
            groupedPath + "2025-12-15": grouped([("AAPL", 105)]),
            groupedPath + "2025-12-12": grouped([("AAPL", 100)])
        ])
        let quotes = try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL"])
        #expect(quotes["AAPL"]?.price == 105)
        #expect(quotes["AAPL"]?.changePercent == 5)
    }

    @Test func rateLimitedEverywhereSurfacesRateLimit() async {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.rateLimited),
            groupedPath + "2025-12-16": .failure(.rateLimited),
            groupedPath + "2025-12-15": .failure(.rateLimited),
            groupedPath + "2025-12-12": .failure(.rateLimited),
            groupedPath + "2025-12-11": .failure(.rateLimited),
            groupedPath + "2025-12-10": .failure(.rateLimited)
        ])
        await #expect(throws: NetworkError.rateLimited) {
            try await LiveStocksService(client: client, now: { now }).quotes(for: ["AAPL"])
        }
    }

    @Test func detailQuoteFallsBackWhenSnapshotRateLimited() async throws {
        let client = StubHTTPClient([
            "/v2/snapshot/locale/us/markets/stocks/tickers/AAPL": .failure(.rateLimited),
            "/v2/aggs/ticker/AAPL/range/1/day/2025-12-07/2025-12-17": .success(Data(#"""
            {"status":"OK","results":[
              {"o":98,"h":101,"l":97,"c":100,"v":900,"t":1765515600000},
              {"o":101,"h":106,"l":100,"c":105,"v":1000,"t":1765774800000}
            ]}
            """#.utf8))
        ])
        let quote = try await LiveStocksService(client: client, now: { now }).quote(for: "AAPL")
        #expect(quote.price == 105)
        #expect(quote.isPreviousClose)
    }

    @Test func snapshotPrefersLastTradeAndIgnoresZeroDayValues() async throws {
        let client = StubHTTPClient([
            "/v2/snapshot/locale/us/markets/stocks/tickers/MSFT": .success(Data(#"""
            {"status":"OK","ticker":{"ticker":"MSFT","todaysChangePerc":1.5,
             "day":{"o":0,"h":0,"l":0,"c":0,"v":0},
             "prevDay":{"o":400,"h":410,"l":398,"c":405,"v":100},
             "lastTrade":{"p":411.1}}}
            """#.utf8))
        ])
        let quote = try await LiveStocksService(client: client).quote(for: "MSFT")
        #expect(quote.price == 411.1)
        #expect(quote.open == nil)
        #expect(quote.previousClose == 405)
        #expect(!quote.isPreviousClose)
    }
}

@MainActor
struct StocksViewModelTests {
    @Test func loadsQuotesForWholeWatchlist() async {
        let viewModel = StocksViewModel(service: MockStocksService())
        await viewModel.loadIfNeeded()
        for equity in Watchlist.default {
            #expect(viewModel.quote(for: equity) == .sample(for: equity.ticker))
        }
    }

    @Test func searchFiltersBySymbolOrName() {
        let viewModel = StocksViewModel(service: MockStocksService())
        viewModel.searchText = "nvd"
        #expect(viewModel.filteredEquities.map(\.ticker) == ["NVDA"])
        viewModel.searchText = "visa"
        #expect(viewModel.filteredEquities.map(\.ticker) == ["V"])
        viewModel.searchText = "  "
        #expect(viewModel.filteredEquities == Watchlist.default)
    }

    @Test func lookupSymbolOnlyForUnlistedTickers() {
        let viewModel = StocksViewModel(service: MockStocksService())
        viewModel.searchText = "amd"
        #expect(viewModel.lookupSymbol == "AMD")
        viewModel.searchText = "aapl"
        #expect(viewModel.lookupSymbol == nil)
        viewModel.searchText = "brk.a"
        #expect(viewModel.lookupSymbol == "BRK.A")
        viewModel.searchText = "Microsoft Corp"
        #expect(viewModel.lookupSymbol == nil)
    }

    @Test func missingKeyIsReported() async {
        let viewModel = StocksViewModel(service: MockStocksService(quoteResult: .failure(NetworkError.missingAPIKey)))
        await viewModel.load()
        #expect(viewModel.needsAPIKey)
        #expect(viewModel.errorMessage == nil)
    }

    @Test func otherFailuresShowMessage() async {
        let viewModel = StocksViewModel(service: MockStocksService(quoteResult: .failure(NetworkError.rateLimited)))
        await viewModel.load()
        #expect(!viewModel.needsAPIKey)
        #expect(viewModel.errorMessage == NetworkError.rateLimited.localizedDescription)
    }
}

@MainActor
struct StockDetailViewModelTests {
    @Test func loadsQuoteAndHistoryNewestFirst() async {
        let viewModel = StockDetailViewModel(equity: Watchlist.default[0], service: MockStocksService())
        await viewModel.loadIfNeeded()
        #expect(viewModel.state.value?.quote == .sample)
        #expect(viewModel.state.value?.bars.first == PriceBar.samples.last)
    }

    @Test func historyFailureStillShowsQuote() async {
        let viewModel = StockDetailViewModel(
            equity: Watchlist.default[0],
            service: MockStocksService(barsResult: .failure(NetworkError.rateLimited))
        )
        await viewModel.load()
        #expect(viewModel.state.value?.quote == .sample)
        #expect(viewModel.state.value?.bars.isEmpty == true)
        #expect(viewModel.state.value?.historyError == NetworkError.rateLimited.localizedDescription)
    }

    @Test func endOfDayWatchlistQuoteIsReusedWithoutRequest() async {
        let endOfDay = StockQuote(
            ticker: "AAPL", price: 105, changePercent: 5, open: 101, high: 106, low: 100,
            volume: 1000, previousClose: 100, isPreviousClose: true
        )
        // The quote request would fail; reusing the watchlist quote means it's never made.
        let viewModel = StockDetailViewModel(
            equity: Watchlist.default[0],
            service: MockStocksService(quoteResult: .failure(NetworkError.unauthorized)),
            knownQuote: endOfDay
        )
        await viewModel.load()
        #expect(viewModel.state.value?.quote == endOfDay)
        #expect(viewModel.state.value?.historyError == nil)
    }

    @Test func rateLimitedQuoteFallsBackToWatchlistQuote() async {
        let viewModel = StockDetailViewModel(
            equity: Watchlist.default[0],
            service: MockStocksService(quoteResult: .failure(NetworkError.rateLimited)),
            knownQuote: .sample(for: "AAPL")
        )
        await viewModel.load()
        #expect(viewModel.state.value?.quote == .sample(for: "AAPL"))
    }

    @Test func credentialErrorsAreNotHiddenByWatchlistQuote() async {
        let viewModel = StockDetailViewModel(
            equity: Watchlist.default[0],
            service: MockStocksService(quoteResult: .failure(NetworkError.unauthorized)),
            knownQuote: .sample(for: "AAPL")
        )
        await viewModel.load()
        #expect(viewModel.state == .failed(.message(NetworkError.unauthorized.localizedDescription)))
    }

    @Test func missingKeyMapsToMissingAPIKeyFailure() async {
        let viewModel = StockDetailViewModel(
            equity: Equity(ticker: "AMD", name: nil),
            service: MockStocksService(quoteResult: .failure(NetworkError.missingAPIKey))
        )
        await viewModel.load()
        #expect(viewModel.state == .failed(.missingAPIKey))
    }
}
