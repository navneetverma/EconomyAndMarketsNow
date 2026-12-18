//
//  YieldCurve.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

/// The Treasury yield curve on a given day.
nonisolated public struct YieldCurve: EconomicObservation {
    public let date: Date
    /// Points ordered from shortest to longest maturity.
    public let points: [YieldPoint]

    public func rate(for maturity: String) -> Double? {
        points.first { $0.maturity == maturity }?.rate
    }
}
