//
//  ChangeBadge.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/5/26.
//

import SwiftUI

/// A tinted badge showing a signed percent change, e.g. "+0.82%".
public struct ChangeBadge: View {
    private let percent: Double

    /// - Parameter percent: The change in percent units (0.82 means 0.82%).
    public init(percent: Double) {
        self.percent = percent
    }

    public var body: some View {
        let color = MarketColor.forChange(percent)
        Text((percent / 100).formatted(.percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false))))
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(color)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xSmall)
            .background(color.opacity(0.15), in: .capsule)
    }
}

#Preview {
    HStack {
        ChangeBadge(percent: 1.18)
        ChangeBadge(percent: -0.42)
        ChangeBadge(percent: 0)
    }
}
