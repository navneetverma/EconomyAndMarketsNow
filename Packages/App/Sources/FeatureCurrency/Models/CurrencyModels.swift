//
//  CurrencyModels.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import Foundation

/// A currency pair such as EUR/USD.
nonisolated public struct CurrencyPair: Hashable, Identifiable, Sendable {
    public var id: String { "\(base)\(quote)" }
    public let base: String
    public let quote: String

    public init(base: String, quote: String) {
        self.base = base
        self.quote = quote
    }

    public var displayName: String { "\(base)/\(quote)" }

    /// Major pairs shown on the Currency tab. Kept short because each pair is one request
    /// and Massive's free tier allows only a handful of requests per minute.
    public static let majors: [CurrencyPair] = [
        CurrencyPair(base: "EUR", quote: "USD"),
        CurrencyPair(base: "GBP", quote: "USD"),
        CurrencyPair(base: "USD", quote: "JPY"),
        CurrencyPair(base: "USD", quote: "CAD")
    ]
}

/// The previous session's bar for a currency pair.
nonisolated public struct CurrencyPairQuote: Identifiable, Equatable, Sendable {
    public var id: String { pair.id }
    public let pair: CurrencyPair
    public let close: Double
    public let open: Double
    public let date: Date

    /// Session change in percent.
    public var changePercent: Double {
        open == 0 ? 0 : (close - open) / open * 100
    }
}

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

/// Currencies offered in the converter pickers.
nonisolated public enum SupportedCurrencies {
    public static let codes = ["USD", "EUR", "GBP", "JPY", "CHF", "CAD", "AUD", "NZD", "CNY", "INR", "MXN"]
}
