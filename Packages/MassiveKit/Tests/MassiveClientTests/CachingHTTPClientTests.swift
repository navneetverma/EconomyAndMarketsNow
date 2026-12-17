//
//  CachingHTTPClientTests.swift
//  MassiveClientTests
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation
import Testing
@testable import MassiveClient
import MassiveShared
import ResponseCache

private struct Payload: Decodable, Sendable, Equatable {
    let value: Int
}

private func body(_ value: Int) -> Data {
    Data(#"{"value":\#(value)}"#.utf8)
}

/// A loader that returns queued results and counts calls.
private final class StubLoader: HTTPDataLoader, @unchecked Sendable {
    private let lock = NSLock()
    private var results: [Result<Data, any Error>]
    private(set) var callCount = 0

    init(_ results: [Result<Data, any Error>]) {
        self.results = results
    }

    func data<Response>(for endpoint: Endpoint<Response>) async throws -> Data {
        try lock.withLock {
            callCount += 1
            guard !results.isEmpty else { throw NetworkError.transport("No stubbed result") }
            return try results.removeFirst().get()
        }
    }
}

/// A settable clock.
private final class Clock: @unchecked Sendable {
    private let lock = NSLock()
    private var date = Date(timeIntervalSince1970: 1_765_929_600)

    var now: Date { lock.withLock { date } }
    func advance(by seconds: TimeInterval) { lock.withLock { date += seconds } }
}

struct CachingHTTPClientTests {
    private let endpoint = Endpoint<Payload>(path: "/v1/thing", cachePolicy: CachePolicy(maxAge: 60, staleIfErrorFor: 3_600))
    private let clock = Clock()
    private let cache = InMemoryResponseCache()

    private func client(_ loader: StubLoader) -> CachingHTTPClient {
        let clock = clock
        return CachingHTTPClient(loader: loader, cache: cache, now: { clock.now })
    }

    @Test func freshEntryIsServedWithoutNetwork() async throws {
        let loader = StubLoader([.success(body(1))])
        let client = client(loader)
        #expect(try await client.send(endpoint) == Payload(value: 1))
        clock.advance(by: 30)
        #expect(try await client.send(endpoint) == Payload(value: 1))
        #expect(loader.callCount == 1)
    }

    @Test func expiredEntryIsRefetchedAndReplaced() async throws {
        let loader = StubLoader([.success(body(1)), .success(body(2))])
        let client = client(loader)
        _ = try await client.send(endpoint)
        clock.advance(by: 61)
        #expect(try await client.send(endpoint) == Payload(value: 2))
        #expect(await cache.entry(forKey: endpoint.cacheKey)?.data == body(2))
        #expect(loader.callCount == 2)
    }

    @Test(arguments: [
        NetworkError.rateLimited,
        NetworkError.transport("offline"),
        NetworkError.http(statusCode: 503),
        NetworkError.invalidResponse
    ])
    func temporaryFailureFallsBackToSavedData(error: NetworkError) async throws {
        let loader = StubLoader([.success(body(1)), .failure(error)])
        let client = client(loader)
        _ = try await client.send(endpoint)
        let savedAt = clock.now
        clock.advance(by: 600)

        let (value, reported) = try await StaleDataRecorder.recording {
            try await client.send(endpoint)
        }
        #expect(value == Payload(value: 1))
        #expect(reported == savedAt)
    }

    @Test func freshCacheHitIsNotReportedAsStale() async throws {
        let loader = StubLoader([.success(body(1))])
        let client = client(loader)
        _ = try await client.send(endpoint)
        let (_, reported) = try await StaleDataRecorder.recording {
            try await client.send(endpoint)
        }
        #expect(reported == nil)
    }

    @Test func temporaryFailureWithoutSavedDataThrows() async {
        let client = client(StubLoader([.failure(NetworkError.rateLimited)]))
        await #expect(throws: NetworkError.rateLimited) {
            try await client.send(endpoint)
        }
    }

    @Test func savedDataOlderThanStaleWindowIsNotUsed() async throws {
        let client = client(StubLoader([.success(body(1)), .failure(NetworkError.rateLimited)]))
        _ = try await client.send(endpoint)
        clock.advance(by: 3_601)
        await #expect(throws: NetworkError.rateLimited) {
            try await client.send(endpoint)
        }
    }

    @Test(arguments: [NetworkError.forbidden, NetworkError.unauthorized, NetworkError.missingAPIKey, NetworkError.http(statusCode: 404)])
    func credentialAndPlanErrorsAreNeverMasked(error: NetworkError) async throws {
        let client = client(StubLoader([.success(body(1)), .failure(error)]))
        _ = try await client.send(endpoint)
        clock.advance(by: 120)
        await #expect(throws: error) {
            try await client.send(endpoint)
        }
    }

    @Test func nonePolicyBypassesCache() async throws {
        let uncached = Endpoint<Payload>(path: "/v1/thing", cachePolicy: .none)
        let loader = StubLoader([.success(body(1)), .success(body(2))])
        let client = client(loader)
        #expect(try await client.send(uncached) == Payload(value: 1))
        #expect(try await client.send(uncached) == Payload(value: 2))
        #expect(await cache.count == 0)
    }

    @Test func undecodableBodyIsNotStored() async {
        let client = client(StubLoader([.success(Data("not json".utf8))]))
        await #expect(throws: (any Error).self) {
            try await client.send(endpoint)
        }
        #expect(await cache.count == 0)
    }

    @Test func corruptSavedEntryIsIgnored() async throws {
        await cache.store(Data("garbage".utf8), forKey: endpoint.cacheKey, at: clock.now)
        let client = client(StubLoader([.success(body(5))]))
        #expect(try await client.send(endpoint) == Payload(value: 5))
    }

    @Test func recorderCapturesChildTasksAndKeepsOldestDate() async throws {
        let (_, reported) = await StaleDataRecorder.recording {
            async let first: Void = StaleDataRecorder.record(Date(timeIntervalSince1970: 200))
            async let second: Void = StaleDataRecorder.record(Date(timeIntervalSince1970: 100))
            _ = await (first, second)
        }
        #expect(reported == Date(timeIntervalSince1970: 100))
    }
}

struct CacheKeyTests {
    @Test func keyIgnoresQueryOrder() {
        let a = Endpoint<Payload>(path: "/x", queryItems: [.init(name: "b", value: "2"), .init(name: "a", value: "1")])
        let b = Endpoint<Payload>(path: "/x", queryItems: [.init(name: "a", value: "1"), .init(name: "b", value: "2")])
        #expect(a.cacheKey == b.cacheKey)
        #expect(a.cacheKey == "GET /x?a=1&b=2")
    }

    @Test func keyDistinguishesPathsAndValues() {
        let a = Endpoint<Payload>(path: "/x", queryItems: [.init(name: "a", value: "1")])
        let b = Endpoint<Payload>(path: "/x", queryItems: [.init(name: "a", value: "2")])
        let c = Endpoint<Payload>(path: "/y")
        #expect(Set([a.cacheKey, b.cacheKey, c.cacheKey]).count == 3)
        #expect(c.cacheKey == "GET /y")
    }
}
