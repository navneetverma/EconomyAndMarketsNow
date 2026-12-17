//
//  MassiveHTTPClientTests.swift
//  MassiveClientTests
//
//  Created by Navneet Verma on 12/3/26.
//

import Foundation
import Testing
import MassiveAuth
@testable import MassiveClient
import MassiveShared

/// Intercepts requests made through a test `URLSession` and returns a canned response.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var handler: (@Sendable (URLRequest) -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler, let url = request.url else { return }
        let (status, data) = handler(request)
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

private struct Echo: Decodable, Sendable, Equatable {
    let value: Int
}

// Serialized because the stub handler is shared global state.
@Suite(.serialized)
struct MassiveHTTPClientTests {
    private func makeClient(key: String? = "test-key") -> MassiveHTTPClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return MassiveHTTPClient(
            apiKeyProvider: InMemoryAPIKeyStore(key: key),
            session: URLSession(configuration: configuration)
        )
    }

    private let endpoint = Endpoint<Echo>(path: "/v1/echo", queryItems: [URLQueryItem(name: "a", value: "1")])

    @Test func sendsBearerTokenAndDecodes() async throws {
        StubURLProtocol.handler = { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-key")
            #expect(request.url?.absoluteString == "https://api.massive.com/v1/echo?a=1")
            return (200, Data(#"{"value":42}"#.utf8))
        }
        let result = try await makeClient().send(endpoint)
        #expect(result == Echo(value: 42))
    }

    @Test func missingKeyThrowsBeforeRequest() async {
        StubURLProtocol.handler = { _ in
            Issue.record("No request should be made without an API key")
            return (200, Data())
        }
        await #expect(throws: NetworkError.missingAPIKey) {
            try await makeClient(key: nil).send(endpoint)
        }
    }

    @Test(arguments: [
        (401, NetworkError.unauthorized),
        (403, NetworkError.forbidden),
        (429, NetworkError.rateLimited),
        (500, NetworkError.http(statusCode: 500))
    ])
    func mapsStatusCodes(status: Int, expected: NetworkError) async {
        StubURLProtocol.handler = { _ in (status, Data()) }
        await #expect(throws: expected) {
            try await makeClient().send(endpoint)
        }
    }

    @Test func decodingFailure() async {
        StubURLProtocol.handler = { _ in (200, Data(#"{"other":1}"#.utf8)) }
        await #expect {
            try await makeClient().send(endpoint)
        } throws: { error in
            if case NetworkError.decoding = error { return true }
            return false
        }
    }
}
