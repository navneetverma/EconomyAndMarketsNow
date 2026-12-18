//
//  RootView.swift
//  Main
//
//  Created by Navneet Verma on 12/9/26.
//

import FeatureCrypto
import FeatureCurrency
import FeatureEconomy
import FeatureSettings
import FeatureStocks
import MassiveAuth
import Shared
import SwiftUI

/// The app's root: the feature tabs plus the API key settings sheet.
public struct RootView: View {
    private let dependencies: AppDependencies

    @State private var isSettingsPresented = false
    @State private var apiKeyRevision = 0
    @State private var isShowingSplash = true

    /// Shortest time the splash stays up, so it doesn't flash by on fast launches.
    private static let minimumSplashDuration: Duration = .seconds(1.2)

    public init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    public var body: some View {
        TabView {
            Tab("Stocks", systemImage: "chart.line.uptrend.xyaxis") {
                tabContent { StocksRootView(service: dependencies.stocksService) }
            }
            Tab("Crypto", systemImage: "bitcoinsign.circle") {
                tabContent { CryptoRootView(service: dependencies.cryptoService) }
            }
            Tab("Economic Data", systemImage: "building.columns") {
                tabContent { EconomyRootView(service: dependencies.economyService) }
            }
            Tab("Currency", systemImage: "dollarsign.arrow.circlepath") {
                tabContent { CurrencyRootView(service: dependencies.currencyService) }
            }
        }
        .environment(\.apiKeyRevision, apiKeyRevision)
        .environment(\.openAPIKeySettings, OpenAPIKeySettingsAction { isSettingsPresented = true })
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView(keyStore: dependencies.keyStore, responseCache: dependencies.responseCache) {
                apiKeyRevision += 1
            }
        }
        .task(priority: .background) {
            await dependencies.pruneResponseCache()
        }
        // The tabs load their data underneath while the splash is up.
        .overlay {
            if isShowingSplash {
                SplashView()
                    .transition(.opacity)
            }
        }
        .task {
            async let hasKey = dependencies.keyStore.hasKey
            try? await Task.sleep(for: Self.minimumSplashDuration)
            let keyIsStored = await hasKey
            withAnimation(.easeOut(duration: 0.35)) {
                isShowingSplash = false
            }
            // First launch: ask for a key once the splash is gone.
            if !keyIsStored {
                isSettingsPresented = true
            }
        }
    }

    /// Wraps a feature root in a navigation stack with the settings toolbar button.
    private func tabContent<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationStack {
            content()
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Settings", systemImage: "gearshape") {
                            isSettingsPresented = true
                        }
                    }
                }
        }
    }
}

#Preview {
    RootView(dependencies: .preview())
}
