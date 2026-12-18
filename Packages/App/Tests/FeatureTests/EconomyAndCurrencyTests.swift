//
//  EconomyAndCurrencyTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/9/26.
//

import Foundation
import Testing
@testable import FeatureCurrency
@testable import FeatureEconomy
import MassiveAPI
import MassiveShared
import Shared

struct EconomyServiceTests {
    @Test func curveSkipsMissingMaturitiesInOrder() throws {
        let json = Data(#"{"date":"2025-06-02","yield_1_month":4.31,"yield_10_year":4.44,"yield_2_year":3.94}"#.utf8)
        let dto = try JSONDecoder().decode(TreasuryYieldResponse.self, from: json)
        let curve = try #require(LiveEconomyService.curve(from: dto))
        #expect(curve.points.map(\.maturity) == ["1M", "2Y", "10Y"])
    }

    @Test func mapsFundingConditionsReferenceRates() throws {
        let json = Data(#"""
        {"date":"2025-06-02","secured_overnight_financing_rate":4.31,"sofr_25th_percentile":4.28,
         "sofr_75th_percentile":4.32,"sofr_volume":2214,"overnight_bank_funding_rate":4.32,
         "fed_funds_target_lower":4.25,"fed_funds_target_upper":4.5}
        """#.utf8)
        let dto = try JSONDecoder().decode(FundingConditionsResponse.self, from: json)
        let reading = try #require(LiveEconomyService.reading(from: dto))
        #expect(reading.sofr == .init(rate: 4.31, percentile25: 4.28, percentile75: 4.32, volume: 2214))
        #expect(reading.obfr.rate == 4.32)
        #expect(reading.obfr.volume == nil)
        #expect(reading.tgcr.rate == nil)
    }

    @Test func mapsLaborMarketAndExpectations() throws {
        let labor = try JSONDecoder().decode(
            LaborMarketResponse.self,
            from: Data(#"{"date":"2024-12-01","unemployment_rate":4.2,"labor_force_participation_rate":62.5}"#.utf8)
        )
        let laborReading = try #require(LiveEconomyService.reading(from: labor))
        #expect(laborReading.participationRate == 62.5)
        #expect(laborReading.jobOpenings == nil)

        let expectations = try JSONDecoder().decode(
            InflationExpectationsResponse.self,
            from: Data(#"{"date":"2025-06-17","forward_years_5_to_10":2.6,"model_30_year":3}"#.utf8)
        )
        let expectationsReading = try #require(LiveEconomyService.reading(from: expectations))
        #expect(expectationsReading.forward5Year5Year == 2.6)
        #expect(expectationsReading.model30Year == 3)
    }

    @Test func malformedDateIsDropped() throws {
        let dto = try JSONDecoder().decode(LaborMarketResponse.self, from: Data(#"{"date":"12/01/2024"}"#.utf8))
        #expect(LiveEconomyService.reading(from: dto) == nil)
    }
}

@MainActor
struct EconomyViewModelTests {
    @Test func datasetsLoadIndependently() async {
        let viewModel = EconomyViewModel(service: MockEconomyService())
        await viewModel.laborMarket.loadIfNeeded()
        #expect(viewModel.laborMarket.state.value == EconomySamples.laborMarket)
        // Other datasets aren't requested until their list is opened.
        #expect(viewModel.fundingConditions.state == .idle)
        #expect(viewModel.inflationExpectations.state == .idle)
    }

    @Test func loadIfNeededDoesNotRefetchLoadedData() async {
        let counter = CallCounter()
        let dataset = DatasetViewModel<LaborMarketReading> {
            await counter.increment()
            return EconomySamples.laborMarket
        }
        await dataset.loadIfNeeded()
        await dataset.loadIfNeeded()
        #expect(await counter.count == 1)
    }

    @Test func failureSurfacesMessage() async {
        let viewModel = EconomyViewModel(service: MockEconomyService(error: NetworkError.rateLimited))
        await viewModel.fundingConditions.load()
        #expect(viewModel.fundingConditions.state == .failed(.message(NetworkError.rateLimited.localizedDescription)))
    }

    @Test func missingKeyRetriesOnNextLoadIfNeeded() async {
        let viewModel = EconomyViewModel(service: MockEconomyService(error: NetworkError.missingAPIKey))
        await viewModel.treasuryYields.loadIfNeeded()
        #expect(viewModel.treasuryYields.state == .failed(.missingAPIKey))
        #expect(viewModel.treasuryYields.state.needsLoad)
    }
}

private actor CallCounter {
    private(set) var count = 0
    func increment() { count += 1 }
}

@MainActor
struct CurrencyViewModelTests {
    @Test func quotesKeepPairOrder() async {
        let viewModel = CurrencyViewModel(service: MockCurrencyService())
        await viewModel.loadIfNeeded()
        #expect(viewModel.quotesState.value?.map(\.pair) == CurrencyPair.majors)
    }

    @Test func convertUsesServiceRate() async {
        let viewModel = CurrencyViewModel(service: MockCurrencyService(rate: 2))
        viewModel.amount = 50
        await viewModel.convert()
        #expect(viewModel.conversionState.value?.converted == 100)
    }

    @Test func cannotConvertSameCurrency() {
        let viewModel = CurrencyViewModel(service: MockCurrencyService())
        viewModel.toCurrency = viewModel.fromCurrency
        #expect(!viewModel.canConvert)
    }

    @Test func swapResetsResult() async {
        let viewModel = CurrencyViewModel(service: MockCurrencyService())
        await viewModel.convert()
        viewModel.swapCurrencies()
        #expect(viewModel.fromCurrency == "EUR")
        #expect(viewModel.conversionState == .idle)
    }
}
