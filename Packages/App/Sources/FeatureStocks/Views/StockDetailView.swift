import Charts
import DesignSystem
import Shared
import SwiftUI

/// Quote, price chart and daily history for one equity.
struct StockDetailView: View {
    @State private var viewModel: StockDetailViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision

    init(equity: Equity, service: any StocksServiceProtocol) {
        _viewModel = State(initialValue: StockDetailViewModel(equity: equity, service: service))
    }

    var body: some View {
        LoadStateView(viewModel.state, retry: { await viewModel.load() }) { detail in
            StockDetailList(equity: viewModel.equity, detail: detail, savedDataDate: viewModel.savedDataDate)
                .refreshable { await viewModel.load() }
        }
        .navigationTitle(viewModel.equity.ticker)
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}

/// Bars start at midnight US Eastern; formatting in UTC keeps the trading day correct in every
/// time zone. Format to a `String` first: `Text(_:format:)` would apply the environment's time zone.
private let tradingDayFormat = Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day().year()

private struct StockDetailList: View {
    let equity: Equity
    let detail: StockDetail
    let savedDataDate: Date?

    var body: some View {
        List {
            if let savedDataDate {
                SavedDataNote(date: savedDataDate)
            }
            Section {
                QuoteHeader(equity: equity, quote: detail.quote)
                if detail.bars.count > 1 {
                    PriceChart(bars: detail.bars)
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

            Section("Daily Closes") {
                if detail.bars.isEmpty {
                    Text("No recent trading days.")
                        .foregroundStyle(.detailText)
                }
                ForEach(detail.bars) { bar in
                    LabeledContent {
                        Text(bar.close.priceFormatted())
                            .monospacedDigit()
                            .foregroundStyle(.detailText)
                    } label: {
                        Text(bar.date.formatted(tradingDayFormat))
                    }
                }
            }
        }
    }
}

private struct QuoteHeader: View {
    let equity: Equity
    let quote: StockQuote

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            if let name = equity.name {
                Text(name)
                    .font(.headline)
                    .foregroundStyle(.detailText)
            }
            HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                Text(quote.price.priceFormatted())
                    .font(.largeTitle.weight(.bold))
                    .monospacedDigit()
                if let change = quote.changePercent {
                    ChangeBadge(percent: change)
                }
            }
            if quote.isPreviousClose {
                Text("At last market close")
                    .font(.footnote)
                    .foregroundStyle(.detailText)
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }
}

/// A line chart of daily closes, green when the period is up and red when it's down.
private struct PriceChart: View {
    /// Newest first, as stored in `StockDetail`.
    let bars: [PriceBar]

    private var chronological: [PriceBar] { bars.reversed() }

    private var color: Color {
        guard let first = chronological.first, let last = chronological.last else { return MarketColor.flat }
        return MarketColor.forChange(last.close - first.close)
    }

    private var lowestClose: Double {
        bars.map(\.close).min() ?? 0
    }

    /// Charts label axes in the device's time zone, so plot each bar at local noon of its
    /// trading day (taken from the UTC calendar day) to keep axis dates correct everywhere.
    private func plotDate(for bar: PriceBar) -> Date {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = .gmt
        var parts = utc.dateComponents([.year, .month, .day], from: bar.date)
        parts.hour = 12
        return Calendar.current.date(from: parts) ?? bar.date
    }

    var body: some View {
        Chart(chronological) { bar in
            AreaMark(
                x: .value("Date", plotDate(for: bar)),
                yStart: .value("Low", lowestClose),
                yEnd: .value("Close", bar.close)
            )
            .foregroundStyle(
                LinearGradient(colors: [color.opacity(0.25), color.opacity(0)], startPoint: .top, endPoint: .bottom)
            )
            LineMark(x: .value("Date", plotDate(for: bar)), y: .value("Close", bar.close))
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 2))
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear)) {
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .frame(height: 180)
        .padding(.vertical, Spacing.small)
        .accessibilityLabel(Text("Price chart"))
        .accessibilityValue(Text(accessibilitySummary))
    }

    private var accessibilitySummary: String {
        guard let first = chronological.first, let last = chronological.last else { return "" }
        return String(localized: "From \(first.close.priceFormatted()) to \(last.close.priceFormatted())")
    }
}

#Preview("Detail") {
    NavigationStack {
        StockDetailView(equity: Watchlist.default[0], service: MockStocksService())
    }
}
