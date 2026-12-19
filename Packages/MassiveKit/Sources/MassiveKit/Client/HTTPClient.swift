//
//  HTTPClient.swift
//  MassiveClient
//
//  Created by Navneet Verma on 12/3/26.
//

import Foundation
import MassiveShared

/// The abstraction feature services depend on to talk to the Massive REST API.
public protocol HTTPClient: Sendable {
    func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response
}

/// Fetches raw, status-validated response bodies. Used by `CachingHTTPClient`, which needs
/// the bytes to store them.
public protocol HTTPDataLoader: Sendable {
    func data<Response>(for endpoint: Endpoint<Response>) async throws -> Data
}

/// Decodes a JSON response body, mapping failures to `NetworkError.decoding`.
func decode<Response: Decodable>(_ type: Response.Type, from data: Data) throws -> Response {
    do {
        return try JSONDecoder().decode(type, from: data)
    } catch {
        throw NetworkError.decoding(String(describing: error))
    }
}
