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

    public func convert(amount: Double, from: String, to: String) async throws -> CurrencyConversion {
        let dto = try await client.send(ForexAPI.conversion(from: from, to: to, amount: amount))
        return CurrencyConversion(
            from: dto.from,
            to: dto.to,
            amount: dto.initialAmount,
            converted: dto.converted,
            quotedAt: dto.last.map { DateUtils.date(fromEpochMilliseconds: $0.timestamp) }
        )
    }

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
        CurrencyConversion(from: from, to: to, amount: amount, converted: amount * rate, quotedAt: .now)
    }

    public func previousClose(for pair: CurrencyPair) async throws -> CurrencyPairQuote {
        if let quoteError { throw quoteError }
        let close = pair.quote == "JPY" ? 154.32 : 1.0 + Double(pair.base.count) * 0.08
        return CurrencyPairQuote(pair: pair, close: close, open: close * 0.997, date: .now)
    }
}
