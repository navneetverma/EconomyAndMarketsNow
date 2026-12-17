//
//  EconomyModels.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

/// A dated observation from one of the economic datasets.
nonisolated public protocol EconomicObservation: Identifiable, Hashable, Sendable where ID == Date {
    var date: Date { get }
}

nonisolated extension EconomicObservation {
    public var id: Date { date }
}

/// A yield at one point on the Treasury curve.
nonisolated public struct YieldPoint: Identifiable, Hashable, Sendable {
    public var id: String { maturity }
    /// Short maturity label, e.g. "3M" or "10Y".
    public let maturity: String
    /// Yield in percent units.
    public let rate: Double
}

/// The Treasury yield curve on a given day.
nonisolated public struct YieldCurve: EconomicObservation {
    public let date: Date
    /// Points ordered from shortest to longest maturity.
    public let points: [YieldPoint]

    public func rate(for maturity: String) -> Double? {
        points.first { $0.maturity == maturity }?.rate
    }
}

/// One monthly inflation observation.
nonisolated public struct InflationReading: EconomicObservation {
    public let date: Date
    /// Headline CPI year-over-year change, in percent.
    public let cpiYearOverYear: Double?
    public let cpi: Double?
    public let cpiCore: Double?
    public let pce: Double?
    public let pceCore: Double?
    /// Personal consumption expenditures, in billions of USD.
    public let pceSpending: Double?
}

/// One inflation expectations observation. Values are annualized percentages.
nonisolated public struct InflationExpectationsReading: EconomicObservation {
    public let date: Date
    /// Market-implied (breakeven) expectations from Treasury vs. TIPS yields.
    public let market5Year: Double?
    public let market10Year: Double?
    /// 5-year, 5-year forward expected inflation.
    public let forward5Year5Year: Double?
    /// Cleveland Fed model estimates.
    public let model1Year: Double?
    public let model5Year: Double?
    public let model10Year: Double?
    public let model30Year: Double?
}

/// One monthly labor market observation.
nonisolated public struct LaborMarketReading: EconomicObservation {
    public let date: Date
    /// Percent of the labor force.
    public let unemploymentRate: Double?
    /// Percent of the civilian noninstitutional population.
    public let participationRate: Double?
    /// USD per hour, private nonfarm employees.
    public let averageHourlyEarnings: Double?
    /// Total nonfarm job openings, in thousands.
    public let jobOpenings: Double?
}

/// One day of U.S. overnight funding conditions.
/// Rates are percentages; volumes and Fed operation amounts are in billions of USD.
nonisolated public struct FundingConditionsReading: EconomicObservation {
    /// A reference rate with its transaction-rate distribution and volume.
    public struct ReferenceRate: Hashable, Sendable {
        public let rate: Double?
        public let percentile25: Double?
        public let percentile75: Double?
        public let volume: Double?
    }

    public let date: Date
    public let fedFundsTargetLower: Double?
    public let fedFundsTargetUpper: Double?
    public let effectiveFedFundsRate: Double?
    public let effectiveFedFundsVolume: Double?
    public let interestOnReserveBalances: Double?
    public let sofr: ReferenceRate
    public let obfr: ReferenceRate
    public let tgcr: ReferenceRate
    public let overnightRepoAmount: Double?
    public let overnightReverseRepoAmount: Double?
    public let financialCommercialPaper90Day: Double?
    public let nonfinancialCommercialPaper90Day: Double?
}
