//
//  APIKeyProvider.swift
//  MassiveAuth
//
//  Created by Navneet Verma on 12/2/26.
//

import Foundation
import MassiveShared

/// Supplies the Massive API key for outgoing requests.
public protocol APIKeyProvider: Sendable {
    /// Returns the current key, or throws `NetworkError.missingAPIKey` when none is configured.
    func apiKey() async throws -> String
}

/// Reads and writes the stored Massive API key.
public protocol APIKeyStoring: APIKeyProvider {
    func storedKey() async -> String?
    func save(_ key: String) async throws
    func delete() async throws
}

extension APIKeyStoring {
    public func apiKey() async throws -> String {
        guard let key = await storedKey(), !key.isEmpty else { throw NetworkError.missingAPIKey }
        return key
    }

    public var hasKey: Bool {
        get async { await storedKey()?.isEmpty == false }
    }
}
