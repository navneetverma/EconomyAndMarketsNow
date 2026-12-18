//
//  StockSnapshotDTO.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation

/// Response of the single-ticker snapshot endpoint.
public struct StockSnapshotResponseDTO: Decodable, Sendable {
    public let status: String?
    public let ticker: TickerSnapshotDTO
}

/// Response of the multi-ticker snapshot endpoint.
public struct StockSnapshotsResponseDTO: Decodable, Sendable {
    public let status: String?
    public let tickers: [TickerSnapshotDTO]

    enum CodingKeys: String, CodingKey {
        case status
        case tickers
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        // Omitted when none of the requested tickers match.
        tickers = try container.decodeIfPresent([TickerSnapshotDTO].self, forKey: .tickers) ?? []
    }
}

public struct TickerSnapshotDTO: Decodable, Sendable {
    public let ticker: String
    public let todaysChange: Double?
    public let todaysChangePerc: Double?
    /// Last update as Unix epoch nanoseconds.
    public let updated: Int64?
    public let day: SnapshotBarDTO?
    public let prevDay: SnapshotBarDTO?
    public let lastTrade: LastTradeDTO?
}

/// An OHLC bar inside a snapshot. Fields can be missing or zero outside market hours.
public struct SnapshotBarDTO: Decodable, Sendable {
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

public struct LastTradeDTO: Decodable, Sendable {
    public let price: Double?

    enum CodingKeys: String, CodingKey {
        case price = "p"
    }
}
