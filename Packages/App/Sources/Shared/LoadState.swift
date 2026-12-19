//
//  LoadState.swift
//  Shared
//
//  Created by Navneet Verma on 12/5/26.
//

import Foundation
import MassiveShared

/// Why a load failed, reduced to what the UI needs to decide how to present it.
public enum LoadFailure: Equatable, Sendable {
    /// No API key is configured; the UI should offer to add one.
    case missingAPIKey
    /// Any other failure, with a user-facing message.
    case message(String)

    public init(_ error: any Error) {
        if case NetworkError.missingAPIKey = error {
            self = .missingAPIKey
        } else {
            self = .message(error.localizedDescription)
        }
    }

    /// A user-facing description of the failure.
    public var message: String {
        switch self {
        case .missingAPIKey: NetworkError.missingAPIKey.localizedDescription
        case .message(let message): message
        }
    }
}

/// Runs `operation` and captures its outcome, so several loads can run concurrently
/// and each failure can be handled on its own.
public func capturingResult<Value>(_ operation: () async throws -> Value) async -> Result<Value, any Error> {
    do {
        return .success(try await operation())
    } catch {
        return .failure(error)
    }
}

/// The lifecycle of asynchronously loaded content shared by all feature ViewModels.
public enum LoadState<Value> {
    case idle
    case loading
    case loaded(Value)
    case failed(LoadFailure)

    public var value: Value? {
        if case .loaded(let value) = self { value } else { nil }
    }

    /// Whether a load should start automatically (nothing loaded yet, or the last attempt failed).
    public var needsLoad: Bool {
        switch self {
        case .idle, .failed: true
        case .loading, .loaded: false
        }
    }
}

extension LoadState: Equatable where Value: Equatable {}
extension LoadState: Sendable where Value: Sendable {}
