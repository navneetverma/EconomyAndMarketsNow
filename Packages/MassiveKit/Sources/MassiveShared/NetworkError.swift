//
//  NetworkError.swift
//  MassiveShared
//
//  Created by Navneet Verma on 12/2/26.
//

import Foundation

/// Errors produced by the Massive networking stack.
public enum NetworkError: Error, Sendable, Equatable {
    /// No API key has been configured.
    case missingAPIKey
    /// The API key was rejected (HTTP 401).
    case unauthorized
    /// The current plan does not include this endpoint (HTTP 403).
    case forbidden
    /// Too many requests (HTTP 429).
    case rateLimited
    /// Any other non-2xx status code.
    case http(statusCode: Int)
    /// The response body could not be decoded into the expected type.
    case decoding(String)
    /// The request failed before a response was received.
    case transport(String)
    /// The response was not an HTTP response.
    case invalidResponse
}

extension NetworkError {
    /// `true` for failures that may succeed later (rate limited, offline, server errors), where
    /// saved data is a reasonable substitute. Credential, plan and decoding errors are not temporary.
    public var isTemporary: Bool {
        switch self {
        case .rateLimited, .transport, .invalidResponse:
            true
        case .http(let statusCode):
            statusCode >= 500
        case .missingAPIKey, .unauthorized, .forbidden, .decoding:
            false
        }
    }
}

extension NetworkError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .missingAPIKey:
            "Add your Massive API key to load data."
        case .unauthorized:
            "Your Massive API key was rejected. Check it in Settings."
        case .forbidden:
            "Your Massive plan doesn't include this data."
        case .rateLimited:
            "Too many requests. Please wait a moment and try again."
        case .http(let statusCode):
            "The server returned an error (\(statusCode))."
        case .decoding:
            "The server response couldn't be read."
        case .transport(let message):
            message
        case .invalidResponse:
            "The server returned an invalid response."
        }
    }
}
