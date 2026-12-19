//
//  CryptoTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import Testing
@testable import FeatureCrypto
import MarketUI
import MassiveShared
import Utils

private func utcDate(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = .gmt
    return calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

struct CryptoServiceTests {
    /// Saturday 2025-12-13, 15:00 UTC — crypto has no weekend gap.
    private let now = utcDate(2025, 12, 13, hour: 15)
    private let groupedPath = "/v2/aggs/grouped/locale/global/market/crypto/"
    private let snapshotsPath = "/v2/snapshot/locale/global/markets/crypto/tickers"

    private func grouped(_ bars: [(String, Double)]) -> Result<Data, NetworkError> {
        let results = bars.map { #"{"T":"\#($0.0)","o":\#($0.1),"h":\#($0.1),"l":\#($0.1),"c":\#($0.1),"v":10,"t":1765497600000}"# }
        return .success(Data(#"{"status":"OK","results":[\#(results.joined(separator: ","))]}"#.utf8))
    }

    @Test func recentDaysIncludeWeekendsAndSkipToday() {
        let days = LiveCryptoService.recentDays(before: now, count: 3).map(DateUtils.dayString(from:))
        #expect(days == ["2025-12-12", "2025-12-11", "2025-12-10"])
    }

    @Test func watchlistUsesSnapshotsWhenAvailable() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .success(Data(#"""
            {"status":"OK","tickers":[{"ticker":"X:BTCUSD","todaysChangePerc":-1.2,"lastTrade":{"p":87000.5}}]}
            """#.utf8))
        ])
        let quotes = try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD", "X:ETHUSD"])
        #expect(quotes["X:BTCUSD"]?.price == 87_000.5)
        #expect(quotes["X:BTCUSD"]?.isEndOfDay == false)
        #expect(quotes["X:ETHUSD"] == nil)
    }

    @Test func watchlistFallsBackToTwoDailySummaries() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-12": grouped([("X:BTCUSD", 110), ("X:ETHUSD", 50), ("X:OTHERUSD", 1)]),
            groupedPath + "2025-12-11": grouped([("X:BTCUSD", 100), ("X:ETHUSD", 50)])
        ])
        let quotes = try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD", "X:ETHUSD"])
        #expect(quotes.keys.sorted() == ["X:BTCUSD", "X:ETHUSD"])
        #expect(quotes["X:BTCUSD"]?.changePercent == 10)
        #expect(quotes["X:BTCUSD"]?.previousClose == 100)
        #expect(quotes["X:ETHUSD"]?.changePercent == 0)
        #expect(quotes["X:BTCUSD"]?.isEndOfDay == true)
        #expect(client.requestedPaths == [snapshotsPath, groupedPath + "2025-12-12", groupedPath + "2025-12-11"])
    }

    @Test func unpublishedDayIsSkipped() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-12": .success(Data(#"{"status":"OK","resultsCount":0}"#.utf8)),
            groupedPath + "2025-12-11": grouped([("X:BTCUSD", 105)]),
            groupedPath + "2025-12-10": grouped([("X:BTCUSD", 100)])
        ])
        let quotes = try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD"])
        #expect(quotes["X:BTCUSD"]?.price == 105)
        #expect(quotes["X:BTCUSD"]?.changePercent == 5)
    }

    @Test func singleQuoteFallsBackToLastTwoDailyBars() async throws {
        let client = StubHTTPClient([
            "/v2/snapshot/locale/global/markets/crypto/tickers/X:BTCUSD": .failure(.forbidden),
            "/v2/aggs/ticker/X:BTCUSD/range/1/day/2025-12-06/2025-12-13": .success(Data(#"""
            {"status":"OK","results":[
              {"o":98,"h":101,"l":97,"c":100,"v":9,"t":1765411200000},
              {"o":101,"h":106,"l":100,"c":105,"v":10,"t":1765497600000}
            ]}
            """#.utf8))
        ])
        let quote = try await LiveCryptoService(client: client, now: { now }).quote(for: "X:BTCUSD")
        #expect(quote.price == 105)
        #expect(quote.previousClose == 100)
        #expect(quote.changePercent == 5)
        #expect(quote.isEndOfDay)
    }

    @Test func rateLimitedSnapshotFallsBackToEndOfDayData() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.rateLimited),
            groupedPath + "2025-12-12": grouped([("X:BTCUSD", 110)]),
            groupedPath + "2025-12-11": grouped([("X:BTCUSD", 100)])
        ])
        let quotes = try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD"])
        #expect(quotes["X:BTCUSD"]?.price == 110)
        #expect(quotes["X:BTCUSD"]?.isEndOfDay == true)
    }

    @Test func detailQuoteFallsBackWhenSnapshotRateLimited() async throws {
        let client = StubHTTPClient([
            "/v2/snapshot/locale/global/markets/crypto/tickers/X:BTCUSD": .failure(.rateLimited),
            "/v2/aggs/ticker/X:BTCUSD/range/1/day/2025-12-06/2025-12-13": .success(Data(#"""
            {"status":"OK","results":[
              {"o":98,"h":101,"l":97,"c":100,"v":9,"t":1765411200000},
              {"o":101,"h":106,"l":100,"c":105,"v":10,"t":1765497600000}
            ]}
            """#.utf8))
        ])
        let quote = try await LiveCryptoService(client: client, now: { now }).quote(for: "X:BTCUSD")
        #expect(quote.price == 105)
        #expect(quote.isEndOfDay)
    }

    @Test func unavailableNewestDayUsesOlderDays() async throws {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-12": .failure(.transport("offline")),
            groupedPath + "2025-12-11": grouped([("X:BTCUSD", 105)]),
            groupedPath + "2025-12-10": grouped([("X:BTCUSD", 100)])
        ])
        let quotes = try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD"])
        #expect(quotes["X:BTCUSD"]?.price == 105)
    }

    @Test func planErrorsAreNotHidden() async {
        let client = StubHTTPClient([
            snapshotsPath: .failure(.forbidden),
            groupedPath + "2025-12-12": .failure(.forbidden)
        ])
        await #expect(throws: NetworkError.forbidden) {
            try await LiveCryptoService(client: client, now: { now }).quotes(for: ["X:BTCUSD"])
        }
    }
}

@MainActor
struct CryptoViewModelTests {
    @Test func loadsQuotesForWholeWatchlist() async {
        let viewModel = CryptoViewModel(service: MockCryptoService())
        await viewModel.loadIfNeeded()
        for asset in CryptoWatchlist.default {
            #expect(viewModel.quote(for: asset) == .sample(for: asset.ticker))
        }
    }

    @Test func searchFiltersBySymbolOrName() {
        let viewModel = CryptoViewModel(service: MockCryptoService())
        viewModel.searchText = "eth"
        #expect(viewModel.filteredAssets.map(\.symbol) == ["ETH"])
        viewModel.searchText = "bitcoin"
        #expect(viewModel.filteredAssets.map(\.symbol) == ["BTC", "BCH"])
    }

    @Test func lookupAssetOnlyForUnlistedSymbols() {
        let viewModel = CryptoViewModel(service: MockCryptoService())
        viewModel.searchText = "pepe"
        #expect(viewModel.lookupAsset?.ticker == "X:PEPEUSD")
        viewModel.searchText = "btc"
        #expect(viewModel.lookupAsset == nil)
        viewModel.searchText = "Bitcoin Cash"
        #expect(viewModel.lookupAsset == nil)
    }

    @Test func missingKeyIsReported() async {
        let viewModel = CryptoViewModel(service: MockCryptoService(error: NetworkError.missingAPIKey))
        await viewModel.load()
        #expect(viewModel.needsAPIKey)
    }

    @Test func detailLoadsNewestFirst() async {
        let asset = CryptoWatchlist.default[0]
        let viewModel = CryptoDetailViewModel(asset: asset, service: MockCryptoService())
        await viewModel.loadIfNeeded()
        #expect(viewModel.state.value?.quote == .sample(for: asset.ticker))
        #expect(viewModel.state.value?.bars.first == CryptoQuote.sampleBars(for: asset.ticker).last)
    }
}

/// Quotes succeed with sample data; daily bars always fail with `barsError`.
private struct HistoryFailingCryptoService: CryptoServiceProtocol {
    let barsError: NetworkError

    func quotes(for tickers: [String]) async throws -> [String: CryptoQuote] { [:] }
    func quote(for ticker: String) async throws -> CryptoQuote { .sample(for: ticker) }
    func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] { throw barsError }
}

@MainActor
struct CryptoDetailViewModelTests {
    @Test func historyFailureStillShowsQuote() async {
        let asset = CryptoWatchlist.default[0]
        let viewModel = CryptoDetailViewModel(asset: asset, service: HistoryFailingCryptoService(barsError: .rateLimited))
        await viewModel.load()
        #expect(viewModel.state.value?.quote == .sample(for: asset.ticker))
        #expect(viewModel.state.value?.historyError == NetworkError.rateLimited.localizedDescription)
    }

    @Test func rateLimitedQuoteFallsBackToWatchlistQuote() async {
        let asset = CryptoWatchlist.default[0]
        let known = CryptoQuote.sample(for: asset.ticker)
        let viewModel = CryptoDetailViewModel(
            asset: asset,
            service: MockCryptoService(error: NetworkError.rateLimited),
            knownQuote: known
        )
        await viewModel.load()
        // Quote comes from the watchlist; the history failure is shown in place of the chart.
        #expect(viewModel.state.value?.quote == known)
        #expect(viewModel.state.value?.historyError != nil)
    }
}

struct PriceFormattingTests {
    @Test func fractionDigitsScaleWithPrice() {
        #expect(priceFractionDigits(for: 87_412.35) == 2)
        #expect(priceFractionDigits(for: 1.92) == 2)
        #expect(priceFractionDigits(for: 0.1298) == 4)
        #expect(priceFractionDigits(for: 0.000012) == 8)
        #expect(priceFractionDigits(for: 0) == 2)
    }
}
