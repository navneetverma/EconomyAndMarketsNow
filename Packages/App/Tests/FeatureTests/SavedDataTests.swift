//
//  SavedDataTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation
import Testing
@testable import FeatureCurrency
@testable import FeatureEconomy
@testable import FeatureSettings
@testable import FeatureStocks
import MarketUI
import MassiveAuth
import MassiveShared
import ResponseCache

/// When the caching client falls back to saved data it calls `StaleDataRecorder.record`.
/// These services do the same, standing in for that client.
nonisolated private let savedAt = Date(timeIntervalSince1970: 1_765_900_000)

private struct SavedStocksService: StocksServiceProtocol {
    func quotes(for tickers: [String]) async throws -> [String: StockQuote] {
        StaleDataRecorder.record(savedAt)
        return try await MockStocksService().quotes(for: tickers)
    }

    func quote(for ticker: String) async throws -> StockQuote {
        StaleDataRecorder.record(savedAt)
        return .sample
    }

    func dailyBars(for ticker: String, days: Int) async throws -> [PriceBar] {
        PriceBar.samples
    }
}

private struct SavedCurrencyService: CurrencyServiceProtocol {
    func convert(amount: Double, from: String, to: String) async throws -> CurrencyConversion {
        StaleDataRecorder.record(savedAt)
        return try await MockCurrencyService().convert(amount: amount, from: from, to: to)
    }

    func previousClose(for pair: CurrencyPair) async throws -> CurrencyPairQuote {
        StaleDataRecorder.record(savedAt)
        return try await MockCurrencyService().previousClose(for: pair)
    }
}

private actor SwitchableSource {
    private(set) var servesSavedData = true
    func goLive() { servesSavedData = false }
}

@MainActor
struct SavedDataViewModelTests {
    @Test func datasetReportsSavedData() async {
        let viewModel = DatasetViewModel<LaborMarketReading> {
            StaleDataRecorder.record(savedAt)
            return EconomySamples.laborMarket
        }
        await viewModel.load()
        #expect(viewModel.savedDataDate == savedAt)
        #expect(viewModel.state.value == EconomySamples.laborMarket)
    }

    @Test func liveReloadClearsSavedDataNote() async {
        let source = SwitchableSource()
        let viewModel = DatasetViewModel<LaborMarketReading> {
            if await source.servesSavedData { StaleDataRecorder.record(savedAt) }
            return EconomySamples.laborMarket
        }
        await viewModel.load()
        #expect(viewModel.savedDataDate == savedAt)

        await source.goLive()
        await viewModel.load()
        #expect(viewModel.savedDataDate == nil)
    }

    @Test func watchlistReportsSavedData() async {
        let viewModel = StocksViewModel(service: SavedStocksService())
        await viewModel.load()
        #expect(viewModel.savedDataDate == savedAt)

        let live = StocksViewModel(service: MockStocksService())
        await live.load()
        #expect(live.savedDataDate == nil)
    }

    @Test func stockDetailReportsSavedDataFromConcurrentRequests() async {
        let viewModel = StockDetailViewModel(equity: Watchlist.default[0], service: SavedStocksService())
        await viewModel.load()
        #expect(viewModel.savedDataDate == savedAt)
    }

    @Test func currencyReportsSavedQuotesAndConversionSeparately() async {
        let viewModel = CurrencyViewModel(service: SavedCurrencyService())
        await viewModel.loadQuotes()
        #expect(viewModel.savedDataDate == savedAt)
        #expect(viewModel.conversionSavedDate == nil)
        await viewModel.convert()
        #expect(viewModel.conversionSavedDate == savedAt)
    }
}

@MainActor
struct ClearSavedDataTests {
    @Test func clearRemovesAllEntries() async {
        let cache = InMemoryResponseCache()
        await cache.store(Data("x".utf8), forKey: "k", at: .now)
        let viewModel = SettingsViewModel(keyStore: InMemoryAPIKeyStore(), responseCache: cache)
        #expect(viewModel.canClearSavedData)
        await viewModel.clearSavedData()
        #expect(await cache.count == 0)
        #expect(viewModel.didClearSavedData)
    }

    @Test func clearIsHiddenWithoutCache() {
        let viewModel = SettingsViewModel(keyStore: InMemoryAPIKeyStore())
        #expect(!viewModel.canClearSavedData)
    }
}
