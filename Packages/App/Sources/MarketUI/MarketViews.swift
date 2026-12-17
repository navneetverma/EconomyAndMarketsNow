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

    public var body: some View {
        HStack(spacing: Spacing.medium) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: symbol)
                    .font(.headline)
                if let name {
                    Text(verbatim: name)
                        .font(.subheadline)
                        .foregroundStyle(.detailText)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: Spacing.small)
            VStack(alignment: .trailing, spacing: Spacing.xSmall) {
                Text(price.map { $0.priceFormatted(fractionDigits: priceFractionDigits(for: $0)) } ?? "—")
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                ChangePill(percent: changePercent)
            }
            .redacted(reason: isLoading ? .placeholder : [])
        }
        .padding(.vertical, Spacing.xSmall)
        .accessibilityElement(children: .combine)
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
