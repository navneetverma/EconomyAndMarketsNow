//
//  StatRow.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/5/26.
//

import SwiftUI

/// A label/value row used in lists of figures.
public struct StatRow<Value: View>: View {
    private let title: LocalizedStringKey
    private let value: Value

    public init(_ title: LocalizedStringKey, @ViewBuilder value: () -> Value) {
        self.title = title
        self.value = value()
    }

    public var body: some View {
        LabeledContent(title) {
            value
                .monospacedDigit()
                // LabeledContent dims values with the translucent secondary style by default.
                .foregroundStyle(.detailText)
        }
    }
}

#Preview {
    List {
        StatRow("Open") { Text(verbatim: "228.90") }
        StatRow("Volume") { Text(verbatim: "48.1M") }
    }
}
