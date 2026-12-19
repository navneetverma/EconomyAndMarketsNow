//
//  CryptoModels.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import MarketUI

/// A crypto asset quoted in U.S. dollars.
nonisolated public struct CryptoAsset: Identifiable, Hashable, Sendable {
    public var id: String { ticker }
    /// Display symbol, e.g. "BTC".
    public let symbol: String
    /// Asset name, when known. Symbols looked up from search have no name.
    public let name: String?

    public init(symbol: String, name: String?) {
        self.symbol = symbol
        self.name = name
    }

    /// Massive's ticker for the USD pair, e.g. "X:BTCUSD".
    public var ticker: String { "X:\(symbol)USD" }
}

nonisolated public enum CryptoWatchlist {
    /// The default watchlist: large-cap crypto assets.
    public static let `default`: [CryptoAsset] = [
        CryptoAsset(symbol: "BTC", name: "Bitcoin"),
        CryptoAsset(symbol: "ETH", name: "Ethereum"),
        CryptoAsset(symbol: "SOL", name: "Solana"),
        CryptoAsset(symbol: "XRP", name: "XRP"),
        CryptoAsset(symbol: "DOGE", name: "Dogecoin"),
        CryptoAsset(symbol: "ADA", name: "Cardano"),
        CryptoAsset(symbol: "AVAX", name: "Avalanche"),
        CryptoAsset(symbol: "LINK", name: "Chainlink"),
        CryptoAsset(symbol: "LTC", name: "Litecoin"),
        CryptoAsset(symbol: "DOT", name: "Polkadot"),
        CryptoAsset(symbol: "BCH", name: "Bitcoin Cash"),
        CryptoAsset(symbol: "XLM", name: "Stellar")
    ]
}

/// The latest quote for a crypto pair, in USD.
nonisolated public struct CryptoQuote: Equatable, Sendable {
    public let ticker: String
    public let price: Double
    /// Percent change versus the previous day's close, when known.
    public let changePercent: Double?
    public let open: Double?
    public let high: Double?
    public let low: Double?
    public let volume: Double?
    public let previousClose: Double?
    /// `true` when the quote is the last completed UTC day's close rather than a live snapshot.
    public let isEndOfDay: Bool

    public init(
        ticker: String,
        price: Double,
        changePercent: Double?,
        open: Double?,
        high: Double?,
        low: Double?,
        volume: Double?,
        previousClose: Double?,
        isEndOfDay: Bool
    ) {
        self.ticker = ticker
        self.price = price
        self.changePercent = changePercent
        self.open = open
        self.high = high
        self.low = low
        self.volume = volume
        self.previousClose = previousClose
        self.isEndOfDay = isEndOfDay
    }
}

/// Everything the crypto detail screen shows.
nonisolated public struct CryptoDetail: Equatable, Sendable {
    public let quote: CryptoQuote
    /// Daily bars, newest first. Empty when the history couldn't load.
    public let bars: [PriceBar]
    /// Why the history couldn't load, shown in place of the chart; `nil` when it loaded.
    public let historyError: String?

    public init(quote: CryptoQuote, bars: [PriceBar], historyError: String? = nil) {
        self.quote = quote
        self.bars = bars
        self.historyError = historyError
    }
}
