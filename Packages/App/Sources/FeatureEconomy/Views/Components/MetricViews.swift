//
//  MetricViews.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import DesignSystem
import SwiftUI

/// A label/value row in a detail screen. Missing values show an em dash,
/// since many series are published on different schedules.
struct MetricRow: View {
    let title: LocalizedStringKey
    let value: String?

    init(_ title: LocalizedStringKey, value: String?) {
        self.title = title
        self.value = value
    }

    var body: some View {
        StatRow(title) {
            if let value {
                Text(value)
            } else {
                Text(verbatim: "—")
                    .foregroundStyle(.detailText)
                    .accessibilityLabel(Text("Not reported"))
            }
        }
    }
}

/// The key figure shown on the trailing side of a list row.
struct HeadlineValue: View {
    let label: LocalizedStringKey
    let value: String?

    init(_ label: LocalizedStringKey, value: String?) {
        self.label = label
        self.value = value
    }

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(value ?? "—")
                .font(.body.weight(.semibold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.detailText)
        }
    }
}
