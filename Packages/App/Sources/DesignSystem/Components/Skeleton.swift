//
//  Skeleton.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/22/26.
//

import SwiftUI

extension View {
    /// Shows this view as a loading skeleton: text and images become rounded gray blocks
    /// with a soft shimmer passing over them, the view stops responding to touches, and
    /// VoiceOver skips the sample values.
    ///
    /// Build the skeleton from the real layout filled with placeholder values, so it has
    /// the same shape as the content that replaces it. Apply it to row content rather than
    /// a whole `List`, so the list's background and navigation title stay as they are.
    /// The shimmer is turned off when Reduce Motion is on (WCAG 2.3.3).
    ///
    /// - Parameter isActive: `false` shows the view normally. The view keeps its identity
    ///   either way, so switching doesn't rebuild it.
    public func skeleton(_ isActive: Bool = true) -> some View {
        modifier(SkeletonModifier(isActive: isActive))
    }
}

private struct SkeletonModifier: ViewModifier {
    let isActive: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds for the highlight to cross the view once.
    private let period: TimeInterval = 1.4

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !isActive || reduceMotion)) { context in
            content
                .redacted(reason: isActive ? .placeholder : [])
                .mask {
                    if isActive && !reduceMotion {
                        shimmer(at: context.date)
                    } else {
                        Rectangle()
                    }
                }
        }
        .allowsHitTesting(!isActive)
        .accessibilityHidden(isActive)
    }

    /// A brighter band sliding from left to right, starting and ending off-screen.
    private func shimmer(at date: Date) -> LinearGradient {
        let progress = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
        let start = -1 + 2 * progress
        return LinearGradient(
            colors: [.black.opacity(0.5), .black, .black.opacity(0.5)],
            startPoint: UnitPoint(x: start, y: 0.5),
            endPoint: UnitPoint(x: start + 1, y: 0.5)
        )
    }
}

#Preview {
    List {
        ForEach(0..<6, id: \.self) { _ in
            HStack {
                VStack(alignment: .leading) {
                    Text(verbatim: "AAPL").font(.headline)
                    Text(verbatim: "Apple Inc.").font(.subheadline)
                }
                Spacer()
                Text(verbatim: "231.42")
            }
            .skeleton()
        }
    }
}
