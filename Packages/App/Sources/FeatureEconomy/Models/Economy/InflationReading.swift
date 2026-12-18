//
//  InflationReading.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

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
