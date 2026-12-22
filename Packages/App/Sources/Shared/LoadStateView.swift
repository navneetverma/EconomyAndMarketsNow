//
//  LoadStateView.swift
//  Shared
//
//  Created by Navneet Verma on 12/5/26.
//

import DesignSystem
import SwiftUI

/// Renders a `LoadState`: a skeleton of the screen while loading, the content once loaded,
/// and the appropriate error or missing-key state on failure.
public struct LoadStateView<Value, Content: View, Placeholder: View>: View {
    private let state: LoadState<Value>
    private let retry: () async -> Void
    private let content: (Value) -> Content
    private let placeholder: Placeholder

    /// - Parameter placeholder: Shown while loading: the screen's layout filled with sample values,
    ///   with `.skeleton()` applied to its rows, so it looks like `content`.
    public init(
        _ state: LoadState<Value>,
        retry: @escaping () async -> Void,
        @ViewBuilder content: @escaping (Value) -> Content,
        @ViewBuilder placeholder: () -> Placeholder
    ) {
        self.state = state
        self.retry = retry
        self.content = content
        self.placeholder = placeholder()
    }

    public var body: some View {
        switch state {
        case .idle, .loading:
            placeholder
                // Skeleton rows are hidden from VoiceOver; say what's happening instead (WCAG 1.3.1).
                .overlay(alignment: .top) {
                    Color.clear
                        .frame(height: 1)
                        .accessibilityElement()
                        .accessibilityLabel(Text("Loading"))
                }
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
