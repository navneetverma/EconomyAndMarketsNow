//
//  CurrencyPair.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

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
