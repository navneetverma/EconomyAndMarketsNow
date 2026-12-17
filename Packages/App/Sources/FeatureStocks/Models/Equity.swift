//
//  Equity.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import Foundation

/// A stock in the watchlist.
nonisolated public struct Equity: Identifiable, Hashable, Sendable {
    public var id: String { ticker }
    public let ticker: String
    /// Company name, when known. Symbols looked up from search have no name.
    public let name: String?

    public init(ticker: String, name: String?) {
        self.ticker = ticker
        self.name = name
    }
}

nonisolated public enum Watchlist {
    /// The default watchlist: large-cap US equities.
    public static let `default`: [Equity] = [
        Equity(ticker: "AAPL", name: "Apple Inc."),
        Equity(ticker: "MSFT", name: "Microsoft Corporation"),
        Equity(ticker: "NVDA", name: "NVIDIA Corporation"),
        Equity(ticker: "GOOGL", name: "Alphabet Inc."),
        Equity(ticker: "AMZN", name: "Amazon.com, Inc."),
        Equity(ticker: "META", name: "Meta Platforms, Inc."),
        Equity(ticker: "TSLA", name: "Tesla, Inc."),
        Equity(ticker: "BRK.B", name: "Berkshire Hathaway Inc."),
        Equity(ticker: "JPM", name: "JPMorgan Chase & Co."),
        Equity(ticker: "V", name: "Visa Inc."),
        Equity(ticker: "WMT", name: "Walmart Inc."),
        Equity(ticker: "NFLX", name: "Netflix, Inc.")
    ]
}
