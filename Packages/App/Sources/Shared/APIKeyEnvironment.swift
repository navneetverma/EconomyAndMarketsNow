//
//  APIKeyEnvironment.swift
//  Shared
//
//  Created by Navneet Verma on 12/5/26.
//

import SwiftUI

/// An action that presents the API key settings sheet. Installed by `Main`, so
/// features can offer "Add API Key" without depending on the settings feature.
public struct OpenAPIKeySettingsAction {
    private let handler: () -> Void

    public init(_ handler: @escaping () -> Void) {
        self.handler = handler
    }

    public func callAsFunction() {
        handler()
    }
}

extension EnvironmentValues {
    @Entry public var openAPIKeySettings = OpenAPIKeySettingsAction {}

    /// Incremented by `Main` whenever the API key changes. Feature roots use it as a
    /// `.task(id:)` so screens that failed for lack of a key reload automatically.
    @Entry public var apiKeyRevision = 0
}
