//
//  CryptoRootView.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import DesignSystem
import MarketUI
import Shared
import SwiftUI

/// Entry point of the Crypto tab: a searchable watchlist that opens a detail screen per asset.
public struct CryptoRootView: View {
    @State private var viewModel: CryptoViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision
    private let service: any CryptoServiceProtocol

    public init(service: any CryptoServiceProtocol) {
        self.service = service
        _viewModel = State(initialValue: CryptoViewModel(service: service))
    }

    public var body: some View {
        content
            .navigationTitle("Crypto")
            .searchable(text: $viewModel.searchText, prompt: "Symbol or name")
            .navigationDestination(for: CryptoAsset.self) { asset in
                CryptoDetailView(asset: asset, service: service, knownQuote: viewModel.quote(for: asset))
            }
            .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.needsAPIKey {
            MissingAPIKeyView()
        } else {
            CryptoWatchlistView(viewModel: viewModel)
        }
    }
}

private struct CryptoWatchlistView: View {
    let viewModel: CryptoViewModel

    var body: some View {
        List {
            if let message = viewModel.errorMessage {
                Section {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.detailText)
                    Button("Try Again") {
                        Task { await viewModel.load() }
                    }
                }
            }

            Section {
                ForEach(viewModel.filteredAssets) { asset in
                    NavigationLink(value: asset) {
                        MarketQuoteRow(
                            symbol: asset.symbol,
                            name: asset.name,
                            price: viewModel.quote(for: asset)?.price,
                            changePercent: viewModel.quote(for: asset)?.changePercent,
                            isLoading: viewModel.isLoadingQuotes
                        )
                    }
                }
            } footer: {
                if viewModel.showsEndOfDay {
                    Text("Prices are as of the last daily close (UTC). Change is versus the day before.")
                } else {
                    Text("Prices in U.S. dollars. Change is over the current UTC day.")
                }
            }

            if let asset = viewModel.lookupAsset {
                Section("Other Assets") {
                    NavigationLink(value: asset) {
                        Label("Look Up \(asset.symbol)", systemImage: "magnifyingglass")
                    }
                }
            }
        }
        .overlay {
            if viewModel.isLoadingQuotes {
                QuotesLoadingIndicator()
            } else if viewModel.filteredAssets.isEmpty && viewModel.lookupAsset == nil {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .refreshable { await viewModel.load() }
    }
}

#Preview("Watchlist") {
    NavigationStack {
        CryptoRootView(service: MockCryptoService())
    }
}

#Preview("Error") {
    NavigationStack {
        CryptoRootView(service: MockCryptoService(error: URLError(.notConnectedToInternet)))
    }
}
