//
//  PriceBar.swift
//  MarketUI
//
//  Created by Navneet Verma on 12/14/26.
//

import DesignSystem
import Foundation

/// One daily OHLC bar for a stock or crypto pair.
nonisolated public struct PriceBar: Identifiable, Equatable, Sendable {
    public var id: Date { date }
    /// Start of the bar's day. Its UTC calendar day is the trading day.
    public let date: Date
    public let open: Double
    public let high: Double
    public let low: Double
    public let close: Double
    public let volume: Double?

    public init(date: Date, open: Double, high: Double, low: Double, close: Double, volume: Double?) {
        self.date = date
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
    }
}

extension Array where Element == PriceBar {
    /// Daily closes as points for `TrendLineChart`.
    public var closingPricePoints: [TrendChartPoint] {
        map { TrendChartPoint(date: $0.date, value: $0.close) }
    }
}

/// How many decimals to show for a price: two for most prices, more for sub-dollar
/// prices such as low-priced crypto (0.0823 → 4 digits, 0.00001234 → 8 digits).
public func priceFractionDigits(for price: Double) -> Int {
    switch abs(price) {
    case 1...: 2
    case 0.01..<1: 4
    case 0: 2
    default: 8
    }
}
