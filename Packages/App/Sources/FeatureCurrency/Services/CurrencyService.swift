//
//  CurrencyService.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import Foundation
import MassiveAPI
import MassiveClient
import MassiveShared
import Utils

/// The Currency feature's view of the network layer.
nonisolated public protocol CurrencyServiceProtocol: Sendable {
    func convert(amount: Double, from: String, to: String) async throws -> CurrencyConversion
    func previousClose(for pair: CurrencyPair) async throws -> CurrencyPairQuote
}

/// Live implementation backed by the Massive REST API.
nonisolated public struct LiveCurrencyService: CurrencyServiceProtocol {
    private let client: any HTTPClient

    public init(client: any HTTPClient) {
        self.client = client
    }

    /// Fetches the rate for one unit and applies it locally, so every amount for a pair shares
    /// one cached response: changing the amount needs no new request, and when offline or over
    /// the API limit the last saved rate still converts any amount.
    public func convert(amount: Double, from: String, to: String) async throws -> CurrencyConversion {
        let dto = try await client.send(ForexAPI.conversion(from: from, to: to, amount: 1, precision: Self.ratePrecision))
        guard dto.initialAmount > 0 else { throw NetworkError.invalidResponse }
        return CurrencyConversion(
            from: dto.from,
            to: dto.to,
            amount: amount,
            rate: dto.converted / dto.initialAmount,
            quotedAt: dto.last.map { DateUtils.date(fromEpochMilliseconds: $0.timestamp) }
        )
    }

    /// Enough decimals for small rates such as JPY→USD (≈0.0064) to stay accurate when multiplied.
    static let ratePrecision = 8

    public func previousClose(for pair: CurrencyPair) async throws -> CurrencyPairQuote {
        let response = try await client.send(ForexAPI.previousClose(from: pair.base, to: pair.quote))
        guard let bar = response.results.first else { throw NetworkError.http(statusCode: 404) }
        return CurrencyPairQuote(
            pair: pair,
            close: bar.close,
            open: bar.open,
            date: DateUtils.date(fromEpochMilliseconds: bar.timestamp)
        )
    }
}

/// Canned data for previews and tests.
nonisolated public struct MockCurrencyService: CurrencyServiceProtocol {
    public var rate: Double
    public var quoteError: (any Error)?

    public init(rate: Double = 0.92, quoteError: (any Error)? = nil) {
        self.rate = rate
        self.quoteError = quoteError
    }

    public func convert(amount: Double, from: String, to: String) async throws -> CurrencyConversion {
        CurrencyConversion(from: from, to: to, amount: amount, rate: rate, quotedAt: .now)
    }

    public func previousClose(for pair: CurrencyPair) async throws -> CurrencyPairQuote {
        if let quoteError { throw quoteError }
        let close = pair.quote == "JPY" ? 154.32 : 1.0 + Double(pair.base.count) * 0.08
        return CurrencyPairQuote(pair: pair, close: close, open: close * 0.997, date: .now)
    }
}
