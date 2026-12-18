//
//  YieldPoint.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

/// A yield at one point on the Treasury curve.
nonisolated public struct YieldPoint: Identifiable, Hashable, Sendable {
    public var id: String { maturity }
    /// Short maturity label, e.g. "3M" or "10Y".
    public let maturity: String
    /// Yield in percent units.
    public let rate: Double
}
