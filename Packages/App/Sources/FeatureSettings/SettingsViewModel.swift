//
//  SettingsViewModel.swift
//  FeatureSettings
//
//  Created by Navneet Verma on 12/9/26.
//

import Foundation
import MassiveAuth
import Observation
import ResponseCache

@Observable
public final class SettingsViewModel {
    /// Text in the API key field.
    public var keyInput = ""
    /// A masked form of the stored key (e.g. "••••3f9a"), or `nil` when none is stored.
    public private(set) var maskedStoredKey: String?
    public private(set) var errorMessage: String?
    /// `true` after saved data has been cleared, to confirm it to the user.
    public private(set) var didClearSavedData = false

    private let keyStore: any APIKeyStoring
    private let responseCache: (any ResponseCaching)?

    public init(keyStore: any APIKeyStoring, responseCache: (any ResponseCaching)? = nil) {
        self.keyStore = keyStore
        self.responseCache = responseCache
    }

    public var canClearSavedData: Bool { responseCache != nil }

    /// Deletes all saved API responses.
    public func clearSavedData() async {
        guard let responseCache else { return }
        await responseCache.removeAll()
        didClearSavedData = true
    }

    public var hasStoredKey: Bool { maskedStoredKey != nil }

    public var canSave: Bool {
        !keyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    public func load() async {
        maskedStoredKey = await keyStore.storedKey().flatMap(Self.mask)
    }

    /// Saves the entered key. Returns `true` on success.
    @discardableResult
    public func save() async -> Bool {
        guard canSave else { return false }
        do {
            try await keyStore.save(keyInput)
            keyInput = ""
            errorMessage = nil
            await load()
            return true
        } catch {
            errorMessage = String(localized: "The key couldn't be saved. Please try again.")
            return false
        }
    }

    /// Removes the stored key. Returns `true` on success.
    @discardableResult
    public func remove() async -> Bool {
        do {
            try await keyStore.delete()
            errorMessage = nil
            maskedStoredKey = nil
            return true
        } catch {
            errorMessage = String(localized: "The key couldn't be removed. Please try again.")
            return false
        }
    }

    static func mask(_ key: String) -> String? {
        guard !key.isEmpty else { return nil }
        return String(repeating: "•", count: 4) + key.suffix(4)
    }
}
