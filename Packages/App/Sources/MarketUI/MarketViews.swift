//
//  MarketViews.swift
//  MarketUI
//
//  Created by Navneet Verma on 12/14/26.
//

import DesignSystem
import Shared
import SwiftUI

/// A watchlist row in the style of Apple's Stocks app: symbol and name on the
/// leading side, price and a colored change pill on the trailing side.
public struct MarketQuoteRow: View {
    private let symbol: String
    private let name: String?
    private let price: Double?
    private let changePercent: Double?
    private let isLoading: Bool

    public init(symbol: String, name: String?, price: Double?, changePercent: Double?, isLoading: Bool) {
        self.symbol = symbol
        self.name = name
        self.price = price
        self.changePercent = changePercent
        self.isLoading = isLoading
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public var body: some View {
        // At accessibility text sizes, stack the price under the name instead of squeezing
        // both onto one line (WCAG 1.4.4, 1.4.10).
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.small))
            : AnyLayout(HStackLayout(spacing: Spacing.medium))

        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: symbol)
                    .font(.headline)
                if let name {
                    Text(verbatim: name)
                        .font(.subheadline)
                        .foregroundStyle(.detailText)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                }
            }
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: Spacing.small)
            }
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: Spacing.xSmall) {
                // While loading, a price-sized sample sets the skeleton block's width.
                Text(isLoading ? "000.00" : formattedPrice ?? "—")
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                ChangePill(percent: changePercent)
            }
            .skeleton(isLoading)
        }
        .padding(.vertical, Spacing.xSmall)
        // One VoiceOver element per row, read as a sentence (WCAG 1.3.1, 4.1.2):
        // "AAPL, Apple Inc." … "231.42, up 1.18 percent".
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(accessibilityName))
        .accessibilityValue(Text(accessibilityPriceValue))
    }

    private var formattedPrice: String? {
        price.map { $0.priceFormatted(fractionDigits: priceFractionDigits(for: $0)) }
    }

    /// Starts with the visible symbol so Voice Control commands match (WCAG 2.5.3).
    private var accessibilityName: String {
        guard let name else { return symbol }
        return "\(symbol), \(name)"
    }

    private var accessibilityPriceValue: String {
        if isLoading { return String(localized: "Loading price") }
        guard let formattedPrice else { return String(localized: "Price not available") }
        return "\(formattedPrice), \(ChangePill.spokenDescription(for: changePercent))"
    }
}

/// The layout of a stock or crypto detail screen filled with sample values,
/// shown as a skeleton while the quote and price history load.
public struct MarketDetailPlaceholder: View {
    private let name: String?
    private let sessionTitle: LocalizedStringKey

    /// - Parameters:
    ///   - name: The asset's name, if known.
    ///   - sessionTitle: The header of the session stats section, matching the loaded screen.
    public init(name: String?, sessionTitle: LocalizedStringKey) {
        self.name = name
        self.sessionTitle = sessionTitle
    }

    private var placeholderValue: some View {
        Text(verbatim: "000.00").skeleton()
    }

    public var body: some View {
        List {
            Section {
                MarketQuoteHeader(name: name ?? "Company Name", price: 100, changePercent: nil)
                    .skeleton()
                RoundedRectangle(cornerRadius: 12)
                    .fill(.quaternary)
                    .frame(height: 180)
                    .padding(.vertical, Spacing.small)
                    .skeleton()
            }

            // Stat titles are known up front, so only the values are skeletons.
            Section(sessionTitle) {
                StatRow("Open") { placeholderValue }
                StatRow("High") { placeholderValue }
                StatRow("Low") { placeholderValue }
                StatRow("Previous Close") { placeholderValue }
                StatRow("Volume") { placeholderValue }
            }

            Section("Daily Closes") {
                ForEach(0..<8, id: \.self) { _ in
                    LabeledContent {
                        Text(verbatim: "000.00")
                    } label: {
                        Text(verbatim: "Dec 00, 2026")
                    }
                    .skeleton()
                }
            }
        }
    }
}

/// The top of a detail screen: name, large price, change badge and an optional note.
public struct MarketQuoteHeader: View {
    private let name: String?
    private let price: Double
    private let changePercent: Double?
    private let note: LocalizedStringKey?

    public init(name: String?, price: Double, changePercent: Double?, note: LocalizedStringKey? = nil) {
        self.name = name
        self.price = price
        self.changePercent = changePercent
        self.note = note
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            if let name {
                Text(verbatim: name)
                    .font(.headline)
                    .foregroundStyle(.detailText)
            }
            HStack(alignment: .firstTextBaseline, spacing: Spacing.medium) {
                Text(price.priceFormatted(fractionDigits: priceFractionDigits(for: price)))
                    .font(.largeTitle.weight(.bold))
                    .monospacedDigit()
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                if let changePercent {
                    ChangeBadge(percent: changePercent)
                }
            }
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.detailText)
            }
        }
        .padding(.vertical, Spacing.xSmall)
    }
}

/// Daily closes, newest first. Days are formatted in UTC so they're correct in every time zone;
/// formatting to a `String` first avoids `Text(_:format:)` applying the environment's time zone.
public struct DailyClosesSection: View {
    private static let dayFormat = Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day().year()

    private let bars: [PriceBar]

    /// - Parameter bars: Newest first.
    public init(bars: [PriceBar]) {
        self.bars = bars
    }

    public var body: some View {
        Section("Daily Closes") {
            if bars.isEmpty {
                Text("No recent trading days.")
                    .foregroundStyle(.detailText)
            }
            ForEach(bars) { bar in
                LabeledContent {
                    Text(bar.close.priceFormatted(fractionDigits: priceFractionDigits(for: bar.close)))
                        .monospacedDigit()
                        .foregroundStyle(.detailText)
                } label: {
                    Text(bar.date.formatted(Self.dayFormat))
                }
            }
        }
    }
}

#Preview("Detail Skeleton") {
    NavigationStack {
        MarketDetailPlaceholder(name: "Apple Inc.", sessionTitle: "Session")
            .navigationTitle("AAPL")
    }
}

#Preview("Watchlist Row Skeleton") {
    List {
        MarketQuoteRow(symbol: "AAPL", name: "Apple Inc.", price: nil, changePercent: nil, isLoading: true)
        MarketQuoteRow(symbol: "MSFT", name: "Microsoft Corporation", price: nil, changePercent: nil, isLoading: true)
    }
}
