//
//  ForexResponses.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation

/// Response of the currency conversion endpoint.
public struct CurrencyConversionResponse: Decodable, Sendable, Equatable {
    public let from: String
    public let to: String
    public let initialAmount: Double
    public let converted: Double
    public let symbol: String?
    public let last: LastQuoteResponse?
}

/// The most recent bid/ask quote used for a conversion.
public struct LastQuoteResponse: Decodable, Sendable, Equatable {
    public let ask: Double
    public let bid: Double
    /// Quote time as Unix epoch milliseconds.
    public let timestamp: Int64
}
