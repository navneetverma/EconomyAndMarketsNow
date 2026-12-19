//
//  AggregateBarResponse.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/3/26.
//

import Foundation

/// Cache key for a daily-bars request that ends "today". It keeps the ticker and the length of
/// the range but drops the dates, which change every day; otherwise saved bars could never be
/// found again after midnight. Different lengths (e.g. a 10-day quote and a 30-day chart) stay separate.
enum DailyBarsCacheKey {
    static func make(ticker: String, from: Date, to: Date, adjusted: Bool) -> String {
        let days = Int((to.timeIntervalSince(from) / 86_400).rounded())
        return "GET /v2/aggs/ticker/\(ticker)/range/1/day?adjusted=\(adjusted)&days=\(days)&sort=asc"
    }
}

/// An OHLC aggregate bar, shared by the stocks and forex aggregate endpoints.
public struct AggregateBarResponse: Decodable, Sendable, Equatable {
    /// Ticker symbol, present on `/prev` responses (e.g. `"C:EURUSD"`).
    public let ticker: String?
    public let open: Double
    public let high: Double
    public let low: Double
    public let close: Double
    public let volume: Double?
    public let volumeWeightedAverage: Double?
    /// Bar start as Unix epoch milliseconds.
    public let timestamp: Int64
    public let transactionCount: Int?

    enum CodingKeys: String, CodingKey {
        case ticker = "T"
        case open = "o"
        case high = "h"
        case low = "l"
        case close = "c"
        case volume = "v"
        case volumeWeightedAverage = "vw"
        case timestamp = "t"
        case transactionCount = "n"
    }

    public init(
        ticker: String? = nil,
        open: Double,
        high: Double,
        low: Double,
        close: Double,
        volume: Double? = nil,
        volumeWeightedAverage: Double? = nil,
        timestamp: Int64,
        transactionCount: Int? = nil
    ) {
        self.ticker = ticker
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
        self.volumeWeightedAverage = volumeWeightedAverage
        self.timestamp = timestamp
        self.transactionCount = transactionCount
    }
}
