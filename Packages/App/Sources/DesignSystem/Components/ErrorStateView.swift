//
//  ErrorStateView.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/5/26.
//

import SwiftUI

/// Full-screen error state with a retry action.
public struct ErrorStateView: View {
    private let message: String
    private let retry: () -> Void

    public init(message: String, retry: @escaping () -> Void) {
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label("Something Went Wrong", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}

#Preview {
    ErrorStateView(message: "The server returned an error (503).") {}
}
