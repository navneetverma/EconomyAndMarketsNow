//
//  SettingsView.swift
//  FeatureSettings
//
//  Created by Navneet Verma on 12/9/26.
//

import DesignSystem
import MassiveAuth
import ResponseCache
import SwiftUI

/// Lets the user add, replace or remove their Massive API key.
public struct SettingsView: View {
    @State private var viewModel: SettingsViewModel
    @Environment(\.dismiss) private var dismiss
    private let onKeyChanged: () -> Void

    /// - Parameters:
    ///   - responseCache: The saved-data store to offer clearing; omit to hide that option.
    ///   - onKeyChanged: Called after the key is saved or removed.
    public init(
        keyStore: any APIKeyStoring,
        responseCache: (any ResponseCaching)? = nil,
        onKeyChanged: @escaping () -> Void = {}
    ) {
        _viewModel = State(initialValue: SettingsViewModel(keyStore: keyStore, responseCache: responseCache))
        self.onKeyChanged = onKeyChanged
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let masked = viewModel.maskedStoredKey {
                        LabeledContent("Current Key") {
                            Text(verbatim: masked)
                                .monospaced()
                                .foregroundStyle(.detailText)
                        }
                    }
                    SecureField(viewModel.hasStoredKey ? "Replace API Key" : "API Key", text: $viewModel.keyInput)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif
                        .onSubmit(save)
                    Button("Save Key", action: save)
                        .disabled(!viewModel.canSave)
                } header: {
                    Text("Massive API Key")
                } footer: {
                    Text("Your key is stored securely in the Keychain on this device.")
                }

                if viewModel.hasStoredKey {
                    Section {
                        Button("Remove Key", role: .destructive) {
                            Task {
                                if await viewModel.remove() { onKeyChanged() }
                            }
                        }
                    }
                }

                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }

                if viewModel.canClearSavedData {
                    Section {
                        Button("Clear Saved Data", role: .destructive) {
                            Task { await viewModel.clearSavedData() }
                        }
                        .disabled(viewModel.didClearSavedData)
                    } header: {
                        Text("Saved Data")
                    } footer: {
                        if viewModel.didClearSavedData {
                            Text("Saved data cleared.")
                        } else {
                            Text("Market data is saved on this device so it stays available offline or when you reach your API limit.")
                        }
                    }
                }

                Section {
                    Link("Get an API key at massive.com", destination: URL(string: "https://massive.com/dashboard/keys")!)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task { await viewModel.load() }
        }
    }

    private func save() {
        Task {
            if await viewModel.save() {
                onKeyChanged()
                dismiss()
            }
        }
    }
}

#Preview {
    SettingsView(keyStore: InMemoryAPIKeyStore(key: "abcd1234efgh5678"), responseCache: InMemoryResponseCache())
}
