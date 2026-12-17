//
//  LoadStateView.swift
//  Shared
//
//  Created by Navneet Verma on 12/5/26.
//

import DesignSystem
import SwiftUI

/// Renders a `LoadState`: a spinner while loading, the content once loaded,
/// and the appropriate error or missing-key state on failure.
public struct LoadStateView<Value, Content: View>: View {
    private let state: LoadState<Value>
    private let retry: () async -> Void
    private let content: (Value) -> Content

    public init(
        _ state: LoadState<Value>,
        retry: @escaping () async -> Void,
        @ViewBuilder content: @escaping (Value) -> Content
    ) {
        self.state = state
        self.retry = retry
        self.content = content
    }

    public var body: some View {
        switch state {
        case .idle, .loading:
            LoadingView()
        case .loaded(let value):
            content(value)
        case .failed(let failure):
            switch failure {
            case .missingAPIKey:
                MissingAPIKeyView()
            case .message(let message):
                ErrorStateView(message: message) {
                    Task { await retry() }
                }
            }
        }
    }
}

/// Shown when a request can't be made because no API key is stored.
public struct MissingAPIKeyView: View {
    @Environment(\.openAPIKeySettings) private var openAPIKeySettings

    public init() {}

    public var body: some View {
        ContentUnavailableView {
            Label("API Key Needed", systemImage: "key")
        } description: {
            Text("Add your Massive API key to load market data.")
        } actions: {
            Button("Add API Key") { openAPIKeySettings() }
                .buttonStyle(.borderedProminent)
        }
    }
}
