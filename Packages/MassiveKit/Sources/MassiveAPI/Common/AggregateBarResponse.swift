//
//  AggregateBarResponse.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/3/26.
//

import Foundation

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
