//
//  InflationExpectationsReading.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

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
