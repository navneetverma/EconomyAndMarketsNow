//
//  CurrencyConversionTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/17/26.
//

import Foundation
import Testing
@testable import FeatureCurrency
import MassiveClient
import MassiveShared
import ResponseCache

nonisolated private func conversionBody(from: String, to: String, rate: Double) -> Data {
    Data(#"{"from":"\#(from)","to":"\#(to)","initialAmount":1,"converted":\#(rate),"status":"success","last":{"ask":\#(rate),"bid":\#(rate),"timestamp":1765929600000}}"#.utf8)
}

/// A loader that returns queued results and counts calls, for running the real caching client.
nonisolated private final class QueueLoader: HTTPDataLoader, @unchecked Sendable {
    private let lock = NSLock()
    private var results: [Result<Data, NetworkError>]
    private(set) var requestedKeys: [String] = []

    init(_ results: [Result<Data, NetworkError>]) {
        self.results = results
    }

    func data<Response>(for endpoint: Endpoint<Response>) async throws -> Data {
        try lock.withLock {
            requestedKeys.append(endpoint.cacheKey)
            guard !results.isEmpty else { throw NetworkError.transport("offline") }
            return try results.removeFirst().get()
        }
    }
}

struct CurrencyConversionTests {
    @Test func requestsUnitRateAndMultipliesLocally() async throws {
        let client = StubHTTPClient(["/v1/conversion/USD/EUR": .success(conversionBody(from: "USD", to: "EUR", rate: 0.92))])
        let conversion = try await LiveCurrencyService(client: client).convert(amount: 250, from: "USD", to: "EUR")
        #expect(conversion.rate == 0.92)
        #expect(abs(conversion.converted - 230) < 0.000_001)
        #expect(conversion.amount == 250)
    }

    @Test func everyAmountRequestsTheSameUnitRate() async throws {
        let loader = QueueLoader([
            .success(conversionBody(from: "USD", to: "EUR", rate: 0.92)),
            .success(conversionBody(from: "USD", to: "EUR", rate: 0.93))
        ])
        let service = LiveCurrencyService(client: CachingHTTPClient(loader: loader, cache: InMemoryResponseCache()))

        let first = try await service.convert(amount: 100, from: "USD", to: "EUR")
        let second = try await service.convert(amount: 2_500, from: "USD", to: "EUR")

        #expect(abs(first.converted - 92) < 0.000_001)
        #expect(abs(second.converted - 2_325) < 0.000_001)
        // Both amounts share one request (and so one saved entry): the rate for 1 unit.
        #expect(Set(loader.requestedKeys).count == 1)
        #expect(loader.requestedKeys.first?.contains("amount=1.0") == true)
    }

    @Test func savedRateConvertsNewAmountWhenOffline() async throws {
        let loader = QueueLoader([
            .success(conversionBody(from: "USD", to: "JPY", rate: 154.3)),
            .failure(.rateLimited)
        ])
        let service = LiveCurrencyService(client: CachingHTTPClient(loader: loader, cache: InMemoryResponseCache()))
        _ = try await service.convert(amount: 1, from: "USD", to: "JPY")

        let conversion = try await service.convert(amount: 10, from: "USD", to: "JPY")
        #expect(abs(conversion.converted - 1_543) < 0.000_001)
    }
}
