//
//  CurrencyConversion.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import Foundation

/// The result of converting an amount between two currencies.
nonisolated public struct CurrencyConversion: Equatable, Sendable {
    public let from: String
    public let to: String
    public let amount: Double
    public let converted: Double
    /// Units of `to` per one unit of `from`.
    public let rate: Double
    public let quotedAt: Date?

    public init(from: String, to: String, amount: Double, rate: Double, quotedAt: Date?) {
        self.from = from
        self.to = to
        self.amount = amount
        self.rate = rate
        self.converted = amount * rate
        self.quotedAt = quotedAt
    }
}
