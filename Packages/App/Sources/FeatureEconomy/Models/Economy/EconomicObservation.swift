//
//  EconomicObservation.swift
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
