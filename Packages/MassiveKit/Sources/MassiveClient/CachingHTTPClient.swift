//
//  CachingHTTPClient.swift
//  MassiveClient
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation
import MassiveShared
import ResponseCache

/// An `HTTPClient` that always tries the network first and falls back to the last saved response:
///
/// 1. The request goes to the network; a successful, decodable body is saved and returned.
/// 2. If the request fails for a temporary reason (rate limited, offline, server error), the last
///    saved response for the same request is returned instead, however old it is.
/// 3. Any other failure, or a temporary one with nothing saved, is thrown.
public struct CachingHTTPClient: HTTPClient {
    private let loader: any HTTPDataLoader
    private let cache: any ResponseCaching

    public init(loader: any HTTPDataLoader, cache: any ResponseCaching) {
        self.loader = loader
        self.cache = cache
    }

    public func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        let key = endpoint.cacheKey
        do {
            let data = try await loader.data(for: endpoint)
            let value = try decode(Response.self, from: data)
            await cache.store(data, forKey: key, at: Date())
            return value
        } catch where Self.isTemporary(error) {
            guard let saved = await cache.entry(forKey: key),
                  let value = try? decode(Response.self, from: saved.data)
            else { throw error }
            return value
        }
    }

    /// Failures worth hiding behind saved data. Credential and plan errors (401/403, missing key)
    /// must surface — Stocks and Crypto rely on 403 to switch to free-plan endpoints — and so must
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
