//
//  CryptoDetailView.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import DesignSystem
import MarketUI
import Shared
import SwiftUI

/// Quote, price chart and daily history for one crypto asset.
struct CryptoDetailView: View {
    @State private var viewModel: CryptoDetailViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision

    /// - Parameter knownQuote: The quote the watchlist already shows, reused or used as a fallback.
    init(asset: CryptoAsset, service: any CryptoServiceProtocol, knownQuote: CryptoQuote? = nil) {
        _viewModel = State(initialValue: CryptoDetailViewModel(asset: asset, service: service, knownQuote: knownQuote))
    }

    var body: some View {
        LoadStateView(viewModel.state, retry: { await viewModel.load() }) { detail in
            CryptoDetailList(asset: viewModel.asset, detail: detail, retry: { await viewModel.load() })
                .refreshable { await viewModel.load() }
        }
        .navigationTitle(viewModel.asset.symbol)
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}

private struct CryptoDetailList: View {
    let asset: CryptoAsset
    let detail: CryptoDetail
    let retry: () async -> Void

    private func price(_ value: Double) -> String {
        value.priceFormatted(fractionDigits: priceFractionDigits(for: value))
    }

    var body: some View {
        List {
            Section {
                MarketQuoteHeader(
                    name: asset.name,
                    price: detail.quote.price,
                    changePercent: detail.quote.changePercent,
                    note: detail.quote.isEndOfDay ? "At last daily close (UTC)" : nil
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

            Section {
                if let open = detail.quote.open {
                    StatRow("Open") { Text(price(open)) }
                }
                if let high = detail.quote.high {
                    StatRow("High") { Text(price(high)) }
                }
                if let low = detail.quote.low {
                    StatRow("Low") { Text(price(low)) }
                }
                if let previousClose = detail.quote.previousClose {
                    StatRow("Previous Close") { Text(price(previousClose)) }
                }
                if let volume = detail.quote.volume {
                    StatRow("Volume") { Text("\(volume.compactFormatted()) \(asset.symbol)") }
                }
            } header: {
                Text(detail.quote.isEndOfDay ? "Last Day (UTC)" : "Today (UTC)")
            }

            if detail.historyError == nil {
                DailyClosesSection(bars: detail.bars)
            }
        }
    }
}

#Preview("Bitcoin") {
    NavigationStack {
        CryptoDetailView(asset: CryptoWatchlist.default[0], service: MockCryptoService())
    }
}

#Preview("Dogecoin") {
    NavigationStack {
        CryptoDetailView(asset: CryptoWatchlist.default[4], service: MockCryptoService())
    }
}
