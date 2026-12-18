//
//  StockSnapshotResponses.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation

/// Response of the single-ticker snapshot endpoint.
public struct StockSnapshotResponse: Decodable, Sendable {
    public let status: String?
    public let ticker: TickerSnapshotResponse
}

/// Response of the multi-ticker snapshot endpoint.
public struct StockSnapshotsResponse: Decodable, Sendable {
    public let status: String?
    public let tickers: [TickerSnapshotResponse]

    enum CodingKeys: String, CodingKey {
        case status
        case tickers
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        // Omitted when none of the requested tickers match.
        tickers = try container.decodeIfPresent([TickerSnapshotResponse].self, forKey: .tickers) ?? []
    }
}

public struct TickerSnapshotResponse: Decodable, Sendable {
    public let ticker: String
    public let todaysChange: Double?
    public let todaysChangePerc: Double?
    /// Last update as Unix epoch nanoseconds.
    public let updated: Int64?
    public let day: SnapshotBarResponse?
    public let prevDay: SnapshotBarResponse?
    public let lastTrade: LastTradeResponse?
}

/// An OHLC bar inside a snapshot. Fields can be missing or zero outside market hours.
public struct SnapshotBarResponse: Decodable, Sendable {
    public let open: Double?
    public let high: Double?
    public let low: Double?
    public let close: Double?
    public let volume: Double?

    enum CodingKeys: String, CodingKey {
        case open = "o"
        case high = "h"
        case low = "l"
        case close = "c"
        case volume = "v"
    }
}

public struct LastTradeResponse: Decodable, Sendable {
    public let price: Double?

    enum CodingKeys: String, CodingKey {
        case price = "p"
    }
}
