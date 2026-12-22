//
//  ChangePill.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/11/26.
//

import SwiftUI

/// A solid, fixed-width pill showing a signed percent change, as in a stock watchlist.
public struct ChangePill: View {
    private let percent: Double?

    /// - Parameter percent: The change in percent units, or `nil` when unknown.
    public init(percent: Double?) {
        self.percent = percent
    }

    @Environment(\.redactionReasons) private var redactionReasons

    public var body: some View {
        Text(label)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.white)
            .lineLimit(1)
            .frame(minWidth: 76, alignment: .trailing)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xSmall)
            .background(fill, in: .rect(cornerRadius: 6))
            .accessibilityLabel(Text(Self.spokenDescription(for: percent)))
    }

    /// Darker fills keep white text at ≥ 4.5:1 (WCAG 1.4.3). As a loading skeleton,
    /// a light fill matches the other placeholder blocks.
    private var fill: AnyShapeStyle {
        redactionReasons.contains(.placeholder)
            ? AnyShapeStyle(.quaternary)
            : AnyShapeStyle(MarketColor.fillForChange(percent))
    }

    private var label: String {
        guard let percent else { return "—" }
        return (percent / 100).formatted(.percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)))
    }

    /// The change in words for VoiceOver, e.g. "up 2.22 percent", "down 1.11 percent", "unchanged".
    /// Direction is spoken rather than relying on the pill's color (WCAG 1.4.1).
    public static func spokenDescription(for percent: Double?) -> String {
        guard let percent else { return String(localized: "change not available") }
        let magnitude = abs(percent).formatted(.number.precision(.fractionLength(2)))
        if percent > 0 { return String(localized: "up \(magnitude) percent") }
        if percent < 0 { return String(localized: "down \(magnitude) percent") }
        return String(localized: "unchanged")
    }
}

#Preview {
    VStack {
        ChangePill(percent: 2.22)
        ChangePill(percent: -1.11)
        ChangePill(percent: 0)
        ChangePill(percent: nil)
    }
}
