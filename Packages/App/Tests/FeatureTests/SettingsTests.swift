//
//  SettingsTests.swift
//  FeatureTests
//
//  Created by Navneet Verma on 12/9/26.
//

import Testing
@testable import FeatureSettings
import MassiveAuth

@MainActor
struct SettingsViewModelTests {
    @Test func saveStoresTrimmedKeyAndMasksIt() async {
        let store = InMemoryAPIKeyStore()
        let viewModel = SettingsViewModel(keyStore: store)
        viewModel.keyInput = "abcdef123456"
        #expect(await viewModel.save())
        #expect(await store.storedKey() == "abcdef123456")
        #expect(viewModel.maskedStoredKey == "••••3456")
        #expect(viewModel.keyInput.isEmpty)
    }

    @Test func blankKeyCannotBeSaved() async {
        let viewModel = SettingsViewModel(keyStore: InMemoryAPIKeyStore())
        viewModel.keyInput = "   "
        #expect(!viewModel.canSave)
        #expect(await viewModel.save() == false)
    }

    @Test func removeClearsKey() async {
        let store = InMemoryAPIKeyStore(key: "abcdef123456")
        let viewModel = SettingsViewModel(keyStore: store)
        await viewModel.load()
        #expect(viewModel.hasStoredKey)
        await viewModel.remove()
        #expect(!viewModel.hasStoredKey)
        #expect(await store.storedKey() == nil)
    }
}
