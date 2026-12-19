//
//  MassiveHTTPClient.swift
//  MassiveClient
//
//  Created by Navneet Verma on 12/3/26.
//

import Foundation
import MassiveAuth
import MassiveShared

/// URLSession-backed `HTTPClient` for the Massive REST API.
public struct MassiveHTTPClient: HTTPClient, HTTPDataLoader {
    public static let defaultBaseURL = URL(string: "https://api.massive.com")!

    private let baseURL: URL
    private let apiKeyProvider: any APIKeyProvider
    private let session: URLSession

    public init(
        baseURL: URL = MassiveHTTPClient.defaultBaseURL,
        apiKeyProvider: any APIKeyProvider,
        session: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.apiKeyProvider = apiKeyProvider
        self.session = session
    }

    public func send<Response>(_ endpoint: Endpoint<Response>) async throws -> Response {
        try decode(Response.self, from: try await data(for: endpoint))
    }

    /// Performs the request and returns the validated response body.
    public func data<Response>(for endpoint: Endpoint<Response>) async throws -> Data {
        let request = try await makeRequest(for: endpoint)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw NetworkError.transport(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse else { throw NetworkError.invalidResponse }
        try Self.validate(statusCode: http.statusCode)
        return data
    }

    /// Builds the URLRequest, attaching the API key as a bearer token.
    func makeRequest<Response>(for endpoint: Endpoint<Response>) async throws -> URLRequest {
        guard let url = endpoint.url(relativeTo: baseURL) else { throw NetworkError.invalidResponse }
        let key = try await apiKeyProvider.apiKey()

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    static func validate(statusCode: Int) throws {
        switch statusCode {
        case 200..<300: return
        case 401: throw NetworkError.unauthorized
        case 403: throw NetworkError.forbidden
        case 429: throw NetworkError.rateLimited
        default: throw NetworkError.http(statusCode: statusCode)
        }
    }
}
