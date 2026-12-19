//
//  Endpoint.swift
//  MassiveShared
//
//  Created by Navneet Verma on 12/2/26.
//

import Foundation

/// HTTP methods used by the Massive REST API.
public enum HTTPMethod: String, Sendable {
    case get = "GET"
}

/// A typed description of a REST request whose decoded response is `Response`.
public struct Endpoint<Response: Decodable & Sendable>: Sendable {
    public let path: String
    public let method: HTTPMethod
    public let queryItems: [URLQueryItem]
    private let customCacheKey: String?

    /// - Parameter cacheKey: Overrides the derived key. Use it when the URL changes over time
    ///   (e.g. a date range ending today) but the saved response should still be found later.
    public init(path: String, method: HTTPMethod = .get, queryItems: [URLQueryItem] = [], cacheKey: String? = nil) {
        self.path = path
        self.method = method
        self.queryItems = queryItems
        self.customCacheKey = cacheKey
    }

    /// Identifies this request in the response cache: method, path and query items sorted by name,
    /// so the same request always maps to the same entry. Credentials are not part of the key.
    public var cacheKey: String {
        if let customCacheKey { return customCacheKey }
        let query = queryItems
            .sorted { ($0.name, $0.value ?? "") < ($1.name, $1.value ?? "") }
            .map { "\($0.name)=\($0.value ?? "")" }
            .joined(separator: "&")
        return query.isEmpty ? "\(method.rawValue) \(path)" : "\(method.rawValue) \(path)?\(query)"
    }

    /// Builds the full URL relative to `baseURL`.
    public func url(relativeTo baseURL: URL) -> URL? {
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else { return nil }
        // Join base path and endpoint path with exactly one slash; host-based URLs require a leading "/".
        let basePath = components.path.hasSuffix("/") ? String(components.path.dropLast()) : components.path
        let endpointPath = path.hasPrefix("/") ? path : "/" + path
        components.path = basePath + endpointPath
        components.queryItems = queryItems.isEmpty ? nil : queryItems
        return components.url
    }
}
