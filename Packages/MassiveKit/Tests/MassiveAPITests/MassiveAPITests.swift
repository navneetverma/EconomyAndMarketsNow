//
//  MassiveAPITests.swift
//  MassiveAPITests
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation
import Testing
@testable import MassiveAPI
import MassiveShared

struct DecodingTests {
    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }

    @Test func treasuryYields() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<TreasuryYieldResponse>.self, from: fixture("treasury_yields"))
        #expect(response.results.count == 2)
        #expect(response.results[0].yield10Year == 4.44)
        #expect(response.results[1].yield1Month == nil)
    }

    @Test func inflation() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<InflationResponse>.self, from: fixture("inflation"))
        #expect(response.results.first?.cpiYearOverYear == 3.18)
    }

    @Test func inflationExpectations() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<InflationExpectationsResponse>.self, from: fixture("inflation_expectations"))
        #expect(response.results.count == 2)
        #expect(response.results[0].market10Year == 2.36)
        // Model estimates are monthly, so daily rows may omit them.
        #expect(response.results[0].model1Year == nil)
        #expect(response.results[1].model30Year == 3)
    }

    @Test func laborMarket() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<LaborMarketResponse>.self, from: fixture("labor_market"))
        let reading = try #require(response.results.first)
        #expect(reading.unemploymentRate == 4.2)
        #expect(reading.jobOpenings == 8098)
        #expect(reading.avgHourlyEarnings == 35.06)
    }

    @Test func fundingConditions() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<FundingConditionsResponse>.self, from: fixture("funding_conditions"))
        let day = try #require(response.results.first)
        #expect(day.securedOvernightFinancingRate == 4.31)
        #expect(day.fedFundsTargetUpper == 4.5)
        #expect(day.fedOvernightReverseRepoTreasuryAmount == 214.5)
        #expect(day.nonfinancialCommercialPaper90dRate == 4.34)
    }

    @Test func conversion() throws {
        let dto = try JSONDecoder().decode(CurrencyConversionResponse.self, from: fixture("conversion"))
        #expect(dto.converted == 73.14)
        #expect(dto.last?.timestamp == 1_605_555_313_000)
    }

    @Test func forexPreviousClose() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<AggregateBarResponse>.self, from: fixture("forex_prev"))
        #expect(response.results.first?.ticker == "C:EURUSD")
        #expect(response.results.first?.close == 1.06206)
    }

    @Test func stockAggregates() throws {
        let response = try JSONDecoder().decode(MassiveListResponse<AggregateBarResponse>.self, from: fixture("stock_aggs"))
        #expect(response.results.count == 2)
        #expect(response.nextURL != nil)
    }

    @Test func stockSnapshot() throws {
        let response = try JSONDecoder().decode(StockSnapshotResponse.self, from: fixture("stock_snapshot"))
        #expect(response.ticker.ticker == "AAPL")
        #expect(response.ticker.lastTrade?.price == 120.47)
        #expect(response.ticker.prevDay?.close == 119.49)
    }

    @Test func multiTickerSnapshot() throws {
        let json = Data(#"""
        {"status":"OK","count":2,"tickers":[
          {"ticker":"AAPL","todaysChangePerc":0.82,"day":{"c":120.42},"prevDay":{"c":119.49}},
          {"ticker":"MSFT","todaysChangePerc":-0.5,"lastTrade":{"p":410.1}}
        ]}
        """#.utf8)
        let response = try JSONDecoder().decode(StockSnapshotsResponse.self, from: json)
        #expect(response.tickers.map(\.ticker) == ["AAPL", "MSFT"])
        #expect(response.tickers[1].lastTrade?.price == 410.1)

        let empty = try JSONDecoder().decode(StockSnapshotsResponse.self, from: Data(#"{"status":"OK","count":0}"#.utf8))
        #expect(empty.tickers.isEmpty)
    }

    @Test func emptyResultsDecodesAsEmptyArray() throws {
        let json = Data(#"{"status":"OK","request_id":"x"}"#.utf8)
        let response = try JSONDecoder().decode(MassiveListResponse<AggregateBarResponse>.self, from: json)
        #expect(response.results.isEmpty)
    }
}

struct EndpointTests {
    private let base = URL(string: "https://api.massive.com")!

    @Test func dailyBarsURL() throws {
        let from = Date(timeIntervalSince1970: 1_577_941_200)
        let to = Date(timeIntervalSince1970: 1_578_027_600)
        let url = try #require(StocksAPI.dailyBars(ticker: "AAPL", from: from, to: to).url(relativeTo: base))
        #expect(url.absoluteString == "https://api.massive.com/v2/aggs/ticker/AAPL/range/1/day/2020-01-02/2020-01-03?adjusted=true&sort=asc")
    }

    @Test func dailyBarsCacheKeyIgnoresDatesButKeepsRangeLength() {
        let day: TimeInterval = 86_400
        let monday = Date(timeIntervalSince1970: 1_765_756_800)
        let tuesday = monday.addingTimeInterval(day)
        // Same 10-day request made on consecutive days shares a saved entry…
        let first = StocksAPI.dailyBars(ticker: "AAPL", from: monday.addingTimeInterval(-10 * day), to: monday)
        let second = StocksAPI.dailyBars(ticker: "AAPL", from: tuesday.addingTimeInterval(-10 * day), to: tuesday)
        #expect(first.cacheKey == second.cacheKey)
        #expect(first.path != second.path)
        // …but a 30-day chart request and other tickers stay separate.
        let chart = StocksAPI.dailyBars(ticker: "AAPL", from: tuesday.addingTimeInterval(-30 * day), to: tuesday)
        let other = StocksAPI.dailyBars(ticker: "MSFT", from: tuesday.addingTimeInterval(-10 * day), to: tuesday)
        #expect(Set([first.cacheKey, chart.cacheKey, other.cacheKey]).count == 3)
        // Crypto and stock bars for different tickers never collide.
        let crypto = CryptoAPI.dailyBars(ticker: "X:BTCUSD", from: monday.addingTimeInterval(-10 * day), to: monday)
        #expect(crypto.cacheKey != first.cacheKey)
    }

    @Test func treasuryYieldsURL() throws {
        let url = try #require(EconomyAPI.treasuryYields(limit: 5).url(relativeTo: base))
        #expect(url.absoluteString == "https://api.massive.com/fed/v1/treasury-yields?sort=date.desc&limit=5")
    }

    @Test func newEconomyURLs() throws {
        #expect(EconomyAPI.inflationExpectations(limit: 3).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/fed/v1/inflation-expectations?sort=date.desc&limit=3")
        #expect(EconomyAPI.laborMarket(limit: 3).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/fed/v1/labor-market?sort=date.desc&limit=3")
        #expect(EconomyAPI.fundingConditions(limit: 3).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/fed/v1/funding-conditions?sort=date.desc&limit=3")
    }

    @Test func stockBatchURLs() throws {
        let snapshots = try #require(StocksAPI.snapshots(tickers: ["AAPL", "BRK.B"]).url(relativeTo: base))
        #expect(snapshots.absoluteString == "https://api.massive.com/v2/snapshot/locale/us/markets/stocks/tickers?tickers=AAPL,BRK.B")

        let day = Date(timeIntervalSince1970: 1_765_929_600) // 2025-12-17 00:00 UTC
        let grouped = try #require(StocksAPI.groupedDaily(date: day).url(relativeTo: base))
        #expect(grouped.absoluteString == "https://api.massive.com/v2/aggs/grouped/locale/us/market/stocks/2025-12-17?adjusted=true")
    }

    @Test func cryptoURLs() throws {
        let day = Date(timeIntervalSince1970: 1_765_929_600) // 2025-12-17 00:00 UTC
        #expect(CryptoAPI.snapshots(tickers: ["X:BTCUSD", "X:ETHUSD"]).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/v2/snapshot/locale/global/markets/crypto/tickers?tickers=X:BTCUSD,X:ETHUSD")
        #expect(CryptoAPI.groupedDaily(date: day).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/v2/aggs/grouped/locale/global/market/crypto/2025-12-17?adjusted=true")
        #expect(CryptoAPI.dailyBars(ticker: "X:BTCUSD", from: day, to: day).url(relativeTo: base)?.absoluteString
            == "https://api.massive.com/v2/aggs/ticker/X:BTCUSD/range/1/day/2025-12-17/2025-12-17?adjusted=true&sort=asc")
    }

    @Test func forexPrevURL() throws {
        let url = try #require(ForexAPI.previousClose(from: "EUR", to: "USD").url(relativeTo: base))
        #expect(url.absoluteString == "https://api.massive.com/v2/aggs/ticker/C:EURUSD/prev")
    }
}
