//
//  CachingHTTPClientTests.swift
//  MassiveKitTests
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation
import Testing
@testable import MassiveKit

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

/// A settable clock for freshness tests.
private final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    init(_ start: Date) {
        current = start
    }

    var now: Date {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }
}

struct CachingHTTPClientTests {
    private let endpoint = Endpoint<Payload>(path: "/v1/thing")
    private let cache = InMemoryResponseCache()

    private func client(_ loader: StubLoader) -> CachingHTTPClient {
        CachingHTTPClient(loader: loader, cache: cache)
    }

    @Test func successIsSavedAndReturned() async throws {
        let client = client(StubLoader([.success(body(1))]))
        #expect(try await client.send(endpoint) == Payload(value: 1))
        #expect(await cache.entry(forKey: endpoint.cacheKey)?.data == body(1))
    }

    @Test func everyLoadUsesTheNetworkAndUpdatesTheSavedValue() async throws {
        let loader = StubLoader([.success(body(1)), .success(body(2))])
        let client = client(loader)
        _ = try await client.send(endpoint)
        #expect(try await client.send(endpoint) == Payload(value: 2))
        #expect(await cache.entry(forKey: endpoint.cacheKey)?.data == body(2))
        #expect(loader.callCount == 2)
    }

    @Test func offlineReturnsLastSavedValue() async throws {
        let client = client(StubLoader([.success(body(1)), .failure(NetworkError.transport("offline"))]))
        _ = try await client.send(endpoint)
        #expect(try await client.send(endpoint) == Payload(value: 1))
    }

    @Test func savedValueIsUsedHoweverOld() async throws {
        let longAgo = Date(timeIntervalSince1970: 0)
        await cache.store(body(7), forKey: endpoint.cacheKey, at: longAgo)
        let client = client(StubLoader([.failure(NetworkError.transport("offline"))]))
        #expect(try await client.send(endpoint) == Payload(value: 7))
    }

    @Test func offlineWithNothingSavedThrows() async {
        let client = client(StubLoader([.failure(NetworkError.transport("offline"))]))
        await #expect(throws: NetworkError.transport("offline")) {
            try await client.send(endpoint)
        }
    }

    @Test(arguments: [
        NetworkError.rateLimited,
        NetworkError.http(statusCode: 503),
        NetworkError.invalidResponse,
        NetworkError.forbidden,
        NetworkError.unauthorized,
        NetworkError.missingAPIKey,
        NetworkError.http(statusCode: 404)
    ])
    func onlineFailuresAreNeverMasked(error: NetworkError) async throws {
        let client = client(StubLoader([.success(body(1)), .failure(error)]))
        _ = try await client.send(endpoint)
        await #expect(throws: error) {
            try await client.send(endpoint)
        }
    }

    @Test func undecodableBodyIsNotStored() async {
        let client = client(StubLoader([.success(Data("not json".utf8))]))
        await #expect(throws: (any Error).self) {
            try await client.send(endpoint)
        }
        #expect(await cache.count == 0)
    }

    @Test func recentSavedValueIsReusedWithoutTheNetwork() async throws {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let loader = StubLoader([.success(body(1)), .success(body(2))])
        let clock = TestClock(start)
        let client = CachingHTTPClient(loader: loader, cache: cache, maxAge: 300, now: { clock.now })

        _ = try await client.send(endpoint)
        clock.now = start.addingTimeInterval(299)
        #expect(try await client.send(endpoint) == Payload(value: 1))
        #expect(loader.callCount == 1)
    }

    @Test func expiredSavedValueIsRequestedAgain() async throws {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let loader = StubLoader([.success(body(1)), .success(body(2))])
        let clock = TestClock(start)
        let client = CachingHTTPClient(loader: loader, cache: cache, maxAge: 300, now: { clock.now })

        _ = try await client.send(endpoint)
        clock.now = start.addingTimeInterval(300)
        #expect(try await client.send(endpoint) == Payload(value: 2))
        #expect(loader.callCount == 2)
    }

    @Test func rateLimitAfterExpiryIsStillReported() async throws {
        let start = Date(timeIntervalSince1970: 1_000_000)
        let clock = TestClock(start)
        let client = CachingHTTPClient(
            loader: StubLoader([.success(body(1)), .failure(NetworkError.rateLimited)]),
            cache: cache,
            maxAge: 300,
            now: { clock.now }
        )

        _ = try await client.send(endpoint)
        clock.now = start.addingTimeInterval(600)
        await #expect(throws: NetworkError.rateLimited) {
            try await client.send(endpoint)
        }
    }

    @Test func corruptSavedEntryIsIgnored() async {
        await cache.store(Data("garbage".utf8), forKey: endpoint.cacheKey, at: Date())
        let client = client(StubLoader([.failure(NetworkError.transport("offline"))]))
        await #expect(throws: NetworkError.transport("offline")) {
            try await client.send(endpoint)
        }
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
