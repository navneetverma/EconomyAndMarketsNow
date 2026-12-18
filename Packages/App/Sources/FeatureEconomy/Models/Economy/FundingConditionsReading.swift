//
//  FundingConditionsReading.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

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
