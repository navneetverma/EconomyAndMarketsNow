//
//  EconomyService.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation
import MassiveAPI
import MassiveClient
import Utils

/// The Economic Data feature's view of the network layer. Every method returns newest first.
nonisolated public protocol EconomyServiceProtocol: Sendable {
    func treasuryYields(limit: Int) async throws -> [YieldCurve]
    func inflation(limit: Int) async throws -> [InflationReading]
    func inflationExpectations(limit: Int) async throws -> [InflationExpectationsReading]
    func laborMarket(limit: Int) async throws -> [LaborMarketReading]
    func fundingConditions(limit: Int) async throws -> [FundingConditionsReading]
}

/// Live implementation backed by the Massive REST API.
nonisolated public struct LiveEconomyService: EconomyServiceProtocol {
    private let client: any HTTPClient

    public init(client: any HTTPClient) {
        self.client = client
    }

    public func treasuryYields(limit: Int) async throws -> [YieldCurve] {
        try await client.send(EconomyAPI.treasuryYields(limit: limit)).results.compactMap(Self.curve(from:))
    }

    public func inflation(limit: Int) async throws -> [InflationReading] {
        try await client.send(EconomyAPI.inflation(limit: limit)).results.compactMap(Self.reading(from:))
    }

    public func inflationExpectations(limit: Int) async throws -> [InflationExpectationsReading] {
        try await client.send(EconomyAPI.inflationExpectations(limit: limit)).results.compactMap(Self.reading(from:))
    }

    public func laborMarket(limit: Int) async throws -> [LaborMarketReading] {
        try await client.send(EconomyAPI.laborMarket(limit: limit)).results.compactMap(Self.reading(from:))
    }

    public func fundingConditions(limit: Int) async throws -> [FundingConditionsReading] {
        try await client.send(EconomyAPI.fundingConditions(limit: limit)).results.compactMap(Self.reading(from:))
    }

    // MARK: Response → domain mapping. Rows with unparseable dates are dropped.

    static func curve(from dto: TreasuryYieldResponse) -> YieldCurve? {
        guard let date = DateUtils.date(fromDayString: dto.date) else { return nil }
        let maturities: [(String, Double?)] = [
            ("1M", dto.yield1Month), ("3M", dto.yield3Month), ("6M", dto.yield6Month),
            ("1Y", dto.yield1Year), ("2Y", dto.yield2Year), ("3Y", dto.yield3Year),
            ("5Y", dto.yield5Year), ("7Y", dto.yield7Year), ("10Y", dto.yield10Year),
            ("20Y", dto.yield20Year), ("30Y", dto.yield30Year)
        ]
        let points = maturities.compactMap { label, rate in
            rate.map { YieldPoint(maturity: label, rate: $0) }
        }
        return YieldCurve(date: date, points: points)
    }

    static func reading(from dto: InflationResponse) -> InflationReading? {
        guard let date = DateUtils.date(fromDayString: dto.date) else { return nil }
        return InflationReading(
            date: date,
            cpiYearOverYear: dto.cpiYearOverYear,
            cpi: dto.cpi,
            cpiCore: dto.cpiCore,
            pce: dto.pce,
            pceCore: dto.pceCore,
            pceSpending: dto.pceSpending
        )
    }

    static func reading(from dto: InflationExpectationsResponse) -> InflationExpectationsReading? {
        guard let date = DateUtils.date(fromDayString: dto.date) else { return nil }
        return InflationExpectationsReading(
            date: date,
            market5Year: dto.market5Year,
            market10Year: dto.market10Year,
            forward5Year5Year: dto.forwardYears5To10,
            model1Year: dto.model1Year,
            model5Year: dto.model5Year,
            model10Year: dto.model10Year,
            model30Year: dto.model30Year
        )
    }

    static func reading(from dto: LaborMarketResponse) -> LaborMarketReading? {
        guard let date = DateUtils.date(fromDayString: dto.date) else { return nil }
        return LaborMarketReading(
            date: date,
            unemploymentRate: dto.unemploymentRate,
            participationRate: dto.laborForceParticipationRate,
            averageHourlyEarnings: dto.avgHourlyEarnings,
            jobOpenings: dto.jobOpenings
        )
    }

    static func reading(from dto: FundingConditionsResponse) -> FundingConditionsReading? {
        guard let date = DateUtils.date(fromDayString: dto.date) else { return nil }
        return FundingConditionsReading(
            date: date,
            fedFundsTargetLower: dto.fedFundsTargetLower,
            fedFundsTargetUpper: dto.fedFundsTargetUpper,
            effectiveFedFundsRate: dto.effectiveFedFundsRate,
            effectiveFedFundsVolume: dto.effectiveFedFundsVolume,
            interestOnReserveBalances: dto.interestOnReserveBalances,
            sofr: .init(
                rate: dto.securedOvernightFinancingRate,
                percentile25: dto.sofr25thPercentile,
                percentile75: dto.sofr75thPercentile,
                volume: dto.sofrVolume
            ),
            obfr: .init(
                rate: dto.overnightBankFundingRate,
                percentile25: dto.obfr25thPercentile,
                percentile75: dto.obfr75thPercentile,
                volume: dto.obfrVolume
            ),
            tgcr: .init(
                rate: dto.triPartyGeneralCollateralRate,
                percentile25: dto.tgcr25thPercentile,
                percentile75: dto.tgcr75thPercentile,
                volume: dto.triPartyGeneralCollateralVolume
            ),
            overnightRepoAmount: dto.fedOvernightRepoTreasuryAmount,
            overnightReverseRepoAmount: dto.fedOvernightReverseRepoTreasuryAmount,
            financialCommercialPaper90Day: dto.financialCommercialPaper90dRate,
            nonfinancialCommercialPaper90Day: dto.nonfinancialCommercialPaper90dRate
        )
    }
}

/// Canned data for previews and tests. Set `error` to make every call fail.
nonisolated public struct MockEconomyService: EconomyServiceProtocol {
    public var error: (any Error)?

    public init(error: (any Error)? = nil) {
        self.error = error
    }

    public func treasuryYields(limit: Int) async throws -> [YieldCurve] { try respond(EconomySamples.yieldCurves) }
    public func inflation(limit: Int) async throws -> [InflationReading] { try respond(EconomySamples.inflation) }
    public func inflationExpectations(limit: Int) async throws -> [InflationExpectationsReading] { try respond(EconomySamples.inflationExpectations) }
    public func laborMarket(limit: Int) async throws -> [LaborMarketReading] { try respond(EconomySamples.laborMarket) }
    public func fundingConditions(limit: Int) async throws -> [FundingConditionsReading] { try respond(EconomySamples.fundingConditions) }

    private func respond<T>(_ value: T) throws -> T {
        if let error { throw error }
        return value
    }
}
