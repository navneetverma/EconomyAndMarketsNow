//
//  LaborMarketReading.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation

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
