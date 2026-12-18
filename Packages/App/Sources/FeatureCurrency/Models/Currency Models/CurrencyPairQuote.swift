//
//  CurrencyPairQuote.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import Foundation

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
