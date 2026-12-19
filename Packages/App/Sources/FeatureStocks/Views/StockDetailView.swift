//
//  StockDetailView.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import DesignSystem
import MarketUI
import MassiveShared
import Shared
import SwiftUI

/// Quote, price chart and daily history for one equity.
struct StockDetailView: View {
    @State private var viewModel: StockDetailViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision

    /// - Parameter knownQuote: The quote the watchlist already shows, reused or used as a fallback.
    init(equity: Equity, service: any StocksServiceProtocol, knownQuote: StockQuote? = nil) {
        _viewModel = State(initialValue: StockDetailViewModel(equity: equity, service: service, knownQuote: knownQuote))
    }

    var body: some View {
        LoadStateView(viewModel.state, retry: { await viewModel.load() }) { detail in
            StockDetailList(equity: viewModel.equity, detail: detail, retry: { await viewModel.load() })
                .refreshable { await viewModel.load() }
        }
        .navigationTitle(viewModel.equity.ticker)
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}

private struct StockDetailList: View {
    let equity: Equity
    let detail: StockDetail
    let retry: () async -> Void

    var body: some View {
        List {
            Section {
                MarketQuoteHeader(
                    name: equity.name,
                    price: detail.quote.price,
                    changePercent: detail.quote.changePercent,
                    note: detail.quote.isPreviousClose ? "At last market close" : nil
                )
                if let historyError = detail.historyError {
                    PriceHistoryUnavailableView(message: historyError, retry: retry)
                } else if detail.bars.count > 1 {
                    TrendLineChart(
                        points: detail.bars.closingPricePoints,
                        xAxisStride: .weekOfYear,
                        // Daily bars are dated by their UTC calendar day.
                        dayTimeZone: .gmt,
                        valueLabel: { $0.priceFormatted(fractionDigits: priceFractionDigits(for: $0)) }
                    )
                }
            }

            Section("Session") {
                if let open = detail.quote.open {
                    StatRow("Open") { Text(open.priceFormatted()) }
                }
                if let high = detail.quote.high {
                    StatRow("High") { Text(high.priceFormatted()) }
                }
                if let low = detail.quote.low {
                    StatRow("Low") { Text(low.priceFormatted()) }
                }
                if let previousClose = detail.quote.previousClose {
                    StatRow("Previous Close") { Text(previousClose.priceFormatted()) }
                }
                if let volume = detail.quote.volume {
                    StatRow("Volume") { Text(volume.compactFormatted()) }
                }
            }

            if detail.historyError == nil {
                DailyClosesSection(bars: detail.bars)
            }
        }
    }
}

#Preview("Detail") {
    NavigationStack {
        StockDetailView(equity: Watchlist.default[0], service: MockStocksService())
    }
}

#Preview("History Unavailable") {
    NavigationStack {
        StockDetailView(
            equity: Watchlist.default[0],
            service: MockStocksService(barsResult: .failure(NetworkError.rateLimited))
        )
    }
}
