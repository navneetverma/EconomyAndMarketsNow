//
//  CachingHTTPClient.swift
//  MassiveKit
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation

/// An `HTTPClient` that avoids repeating recent requests and keeps the app usable offline:
///
/// 1. If a response for the same request was saved less than `maxAge` ago, it's returned without
///    contacting the server. Revisiting a page doesn't spend the API's request allowance again.
/// 2. Otherwise the request goes to the network; a successful, decodable body is saved and returned.
/// 3. If the server can't be reached (no connection, timeout), the last saved response for the
///    same request is returned instead, however old it is.
/// 4. Any other failure — rate limiting, server, credential, plan or decoding errors — is thrown,
///    as is an offline failure with nothing saved.
public struct CachingHTTPClient: HTTPClient {
    private let loader: any HTTPDataLoader
    private let cache: any ResponseCaching
    private let maxAge: TimeInterval
    private let now: @Sendable () -> Date

    /// - Parameter maxAge: How long a saved response is reused before the network is asked again.
    ///   `0` always goes to the network first.
    public init(
        loader: any HTTPDataLoader,
        cache: any ResponseCaching,
        maxAge: TimeInterval = 0,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.loader = loader
        self.cache = cache
        self.maxAge = maxAge
        self.now = now
    }

    public func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        let key = endpoint.cacheKey
        let saved = await cache.entry(forKey: key)

        if let saved, now().timeIntervalSince(saved.storedAt) < maxAge,
           let value = try? decode(Response.self, from: saved.data) {
            return value
        }

        do {
            let data = try await loader.data(for: endpoint)
            let value = try decode(Response.self, from: data)
            await cache.store(data, forKey: key, at: now())
            return value
        } catch let error as NetworkError where error.isOffline {
            guard let saved, let value = try? decode(Response.self, from: saved.data) else { throw error }
            return value
        }
    }
}
