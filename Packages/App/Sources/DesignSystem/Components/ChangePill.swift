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

    public var body: some View {
        Text(label)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(minWidth: 76, alignment: .trailing)
            .padding(.horizontal, Spacing.small)
            .padding(.vertical, Spacing.xSmall)
            .background(color, in: .rect(cornerRadius: 6))
    }

    private var label: String {
        guard let percent else { return "—" }
        return (percent / 100).formatted(.percent.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)))
    }

    private var color: Color {
        guard let percent, percent != 0 else { return .gray }
        return MarketColor.forChange(percent)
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
