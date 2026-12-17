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
