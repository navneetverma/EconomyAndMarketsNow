//
//  StockModels.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/6/26.
//

import Foundation
import MarketUI

/// The latest quote for a stock.
nonisolated public struct StockQuote: Equatable, Sendable {
    public let ticker: String
    public let price: Double
    /// Percent change versus the previous close, when known.
    public let changePercent: Double?
    public let open: Double?
    public let high: Double?
    public let low: Double?
    public let volume: Double?
    public let previousClose: Double?
    /// `true` when the quote is the previous session's close rather than a live snapshot.
    public let isPreviousClose: Bool

    public init(
        ticker: String,
        price: Double,
        changePercent: Double?,
        open: Double?,
        high: Double?,
        low: Double?,
        volume: Double?,
        previousClose: Double?,
        isPreviousClose: Bool
    ) {
        self.ticker = ticker
        self.price = price
        self.changePercent = changePercent
        self.open = open
        self.high = high
        self.low = low
        self.volume = volume
        self.previousClose = previousClose
        self.isPreviousClose = isPreviousClose
    }
}

/// Everything the Stocks screen shows for a ticker.
nonisolated public struct StockDetail: Equatable, Sendable {
    public let quote: StockQuote
    /// Daily bars, newest first. Empty when the history couldn't load.
    public let bars: [PriceBar]
    /// Why the history couldn't load, shown in place of the chart; `nil` when it loaded.
    public let historyError: String?

    public init(quote: StockQuote, bars: [PriceBar], historyError: String? = nil) {
        self.quote = quote
        self.bars = bars
        self.historyError = historyError
    }
}
