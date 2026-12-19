//
//  StocksRootView.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import DesignSystem
import MarketUI
import Shared
import SwiftUI

/// Entry point of the Stocks tab: a searchable watchlist that opens a detail screen per equity.
public struct StocksRootView: View {
    @State private var viewModel: StocksViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision
    private let service: any StocksServiceProtocol

    public init(service: any StocksServiceProtocol) {
        self.service = service
        _viewModel = State(initialValue: StocksViewModel(service: service))
    }

    public var body: some View {
        content
            .navigationTitle("Stocks")
            .searchable(text: $viewModel.searchText, prompt: "Symbol or company")
            .navigationDestination(for: Equity.self) { equity in
                StockDetailView(equity: equity, service: service, knownQuote: viewModel.quote(for: equity))
            }
            .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.needsAPIKey {
            MissingAPIKeyView()
        } else {
            WatchlistView(viewModel: viewModel)
        }
    }
}

private struct WatchlistView: View {
    let viewModel: StocksViewModel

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
                ForEach(viewModel.filteredEquities) { equity in
                    NavigationLink(value: equity) {
                        MarketQuoteRow(
                            symbol: equity.ticker,
                            name: equity.name,
                            price: viewModel.quote(for: equity)?.price,
                            changePercent: viewModel.quote(for: equity)?.changePercent,
                            isLoading: viewModel.isLoadingQuotes
                        )
                    }
                }
            } footer: {
                if viewModel.showsPreviousClose {
                    // Opaque gray: the default footer style is about 3.3:1 on grouped backgrounds (WCAG 1.4.3).
                    Text("Prices are as of the last market close.")
                        .foregroundStyle(.detailText)
                }
            }

            if let symbol = viewModel.lookupSymbol {
                Section {
                    NavigationLink(value: Equity(ticker: symbol, name: nil)) {
                        Label("Look Up \(symbol)", systemImage: "magnifyingglass")
                    }
                } header: {
                    Text("Other Symbols")
                        .foregroundStyle(.detailText)
                }
            }
        }
        .overlay {
            if viewModel.isLoadingQuotes {
                QuotesLoadingIndicator()
            } else if viewModel.filteredEquities.isEmpty && viewModel.lookupSymbol == nil {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .refreshable { await viewModel.load() }
        // Announce load failures, which appear without moving focus (WCAG 4.1.3).
        .onChange(of: viewModel.errorMessage) { _, message in
            guard let message else { return }
            AccessibilityNotification.Announcement(String(localized: "Couldn't load prices. \(message)")).post()
        }
    }
}

#Preview("Watchlist") {
    NavigationStack {
        StocksRootView(service: MockStocksService())
    }
}

#Preview("Error") {
    NavigationStack {
        StocksRootView(service: MockStocksService(quoteResult: .failure(URLError(.notConnectedToInternet))))
    }
}
