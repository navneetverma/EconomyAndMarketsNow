//
//  ForexDTOs.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation

/// Response of the currency conversion endpoint.
public struct CurrencyConversionDTO: Decodable, Sendable, Equatable {
    public let from: String
    public let to: String
    public let initialAmount: Double
    public let converted: Double
    public let symbol: String?
    public let last: LastQuoteDTO?
}

/// The most recent bid/ask quote used for a conversion.
public struct LastQuoteDTO: Decodable, Sendable, Equatable {
    public let ask: Double
    public let bid: Double
    /// Quote time as Unix epoch milliseconds.
    public let timestamp: Int64
}
