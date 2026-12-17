import DesignSystem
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
                StockDetailView(equity: equity, service: service)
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
            if let savedAt = viewModel.savedDataDate {
                SavedDataNote(date: savedAt)
            }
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
                        WatchlistRow(
                            equity: equity,
                            quote: viewModel.quote(for: equity),
                            isLoading: viewModel.isLoadingQuotes
                        )
                    }
                }
            } footer: {
                if viewModel.showsPreviousClose {
                    Text("Prices are as of the last market close.")
                }
            }

            if let symbol = viewModel.lookupSymbol {
                Section("Other Symbols") {
                    NavigationLink(value: Equity(ticker: symbol, name: nil)) {
                        Label("Look Up \(symbol)", systemImage: "magnifyingglass")
                    }
                }
            }
        }
        .overlay {
            if viewModel.filteredEquities.isEmpty && viewModel.lookupSymbol == nil {
                ContentUnavailableView.search(text: viewModel.searchText)
            }
        }
        .refreshable { await viewModel.load() }
    }
}

/// A watchlist row in the style of Apple's Stocks app: symbol and name on the
/// leading side, price and a colored change pill on the trailing side.
private struct WatchlistRow: View {
    let equity: Equity
    let quote: StockQuote?
    let isLoading: Bool

    var body: some View {
        HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text(equity.ticker)
                    .font(.headline)
                if let name = equity.name {
                    Text(name)
                        .font(.subheadline)
                        .foregroundStyle(.detailText)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: Spacing.small)
            VStack(alignment: .trailing, spacing: Spacing.xSmall) {
                Text(quote?.price.priceFormatted() ?? "—")
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                ChangePill(percent: quote?.changePercent)
            }
            .redacted(reason: isLoading ? .placeholder : [])
        }
        .padding(.vertical, Spacing.xSmall)
        .accessibilityElement(children: .combine)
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
