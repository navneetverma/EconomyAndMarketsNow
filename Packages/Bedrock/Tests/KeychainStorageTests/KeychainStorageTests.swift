//
//  KeychainStorageTests.swift
//  KeychainStorageTests
//
//  Created by Navneet Verma on 12/1/26.
//

import Foundation
import Testing
@testable import KeychainStorage

struct KeychainStorageTests {
    @Test func keychainErrorEquality() {
        #expect(KeychainError.unexpectedStatus(-25300) == .unexpectedStatus(-25300))
        #expect(KeychainError.invalidData != .unexpectedStatus(0))
    }

    /// Round-trips a value through the real Keychain. Requires a signed host with
    /// Keychain access (e.g. the app's test bundle); it is skipped under plain `swift test`.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["KEYCHAIN_TESTS"] == "1"))
    func roundTrip() throws {
        let storage = KeychainStorage(service: "KeychainStorageTests.\(UUID().uuidString)")
        let key = "token"
        defer { try? storage.removeValue(forKey: key) }

        #expect(try storage.string(forKey: key) == nil)
        try storage.set("first", forKey: key)
        #expect(try storage.string(forKey: key) == "first")
        try storage.set("second", forKey: key)
        #expect(try storage.string(forKey: key) == "second")
        try storage.removeValue(forKey: key)
        #expect(try storage.string(forKey: key) == nil)
    }
}
