//
//  CachingHTTPClient.swift
//  MassiveClient
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation
import MassiveShared
import ResponseCache

/// An `HTTPClient` that saves responses and reuses them according to each endpoint's `CachePolicy`:
///
/// 1. A saved response younger than `maxAge` is returned without contacting the server.
/// 2. Otherwise the request goes to the network; a successful, decodable body is saved.
/// 3. If the request fails for a temporary reason (rate limited, offline, server error), a saved
///    response younger than `staleIfErrorFor` is returned instead, and its save date is reported
///    through `StaleDataRecorder` so the screen can say it's showing saved data.
public struct CachingHTTPClient: HTTPClient {
    private let loader: any HTTPDataLoader
    private let cache: any ResponseCaching
    private let now: @Sendable () -> Date

    public init(
        loader: any HTTPDataLoader,
        cache: any ResponseCaching,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.loader = loader
        self.cache = cache
        self.now = now
    }

    public func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        let policy = endpoint.cachePolicy
        guard policy.isEnabled else {
            return try decode(Response.self, from: try await loader.data(for: endpoint))
        }

        let key = endpoint.cacheKey
        let saved = await cache.entry(forKey: key)

        if let saved, age(of: saved) < policy.maxAge,
           let value = try? decode(Response.self, from: saved.data) {
            return value
        }

        do {
            let data = try await loader.data(for: endpoint)
            let value = try decode(Response.self, from: data)
            await cache.store(data, forKey: key, at: now())
            return value
        } catch where Self.isTemporary(error) {
            guard let saved, age(of: saved) < policy.staleIfErrorFor,
                  let value = try? decode(Response.self, from: saved.data)
            else { throw error }
            StaleDataRecorder.record(saved.storedAt)
            return value
        }
    }

    private func age(of entry: CacheEntry) -> TimeInterval {
        now().timeIntervalSince(entry.storedAt)
    }

    /// Failures worth hiding behind saved data. Credential and plan errors (401/403, missing key)
    /// must surface — Stocks relies on 403 to switch to free-plan endpoints — and so must
    /// decoding errors and cancellation.
    static func isTemporary(_ error: any Error) -> Bool {
        switch error {
        case NetworkError.rateLimited, NetworkError.transport, NetworkError.invalidResponse:
            true
        case NetworkError.http(let statusCode):
            statusCode >= 500
        default:
            false
        }
    }
}
