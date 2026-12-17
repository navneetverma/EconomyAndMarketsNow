//
//  KeychainAPIKeyProvider.swift
//  MassiveAuth
//
//  Created by Navneet Verma on 12/2/26.
//

import Foundation
import KeychainStorage

/// Stores the Massive API key in the Keychain.
public struct KeychainAPIKeyProvider: APIKeyStoring {
    private static let account = "massive.api-key"
    private let storage: KeychainStorage

    public init(service: String) {
        self.storage = KeychainStorage(service: service)
    }

    public func storedKey() async -> String? {
        try? storage.string(forKey: Self.account)
    }

    public func save(_ key: String) async throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        try storage.set(trimmed, forKey: Self.account)
    }

    public func delete() async throws {
        try storage.removeValue(forKey: Self.account)
    }
}

/// An in-memory key store for previews and tests.
public actor InMemoryAPIKeyStore: APIKeyStoring {
    private var key: String?

    public init(key: String? = nil) {
        self.key = key
    }

    public func storedKey() async -> String? { key }
    public func save(_ key: String) async throws { self.key = key }
    public func delete() async throws { key = nil }
}
