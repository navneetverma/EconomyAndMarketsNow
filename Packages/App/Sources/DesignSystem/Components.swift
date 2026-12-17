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

/// A colored badge showing a signed percent change, e.g. "▲ 0.82%".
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

/// Centered progress indicator for full-screen loading.
public struct LoadingView: View {
    public init() {}

    public var body: some View {
        ProgressView()
            .controlSize(.large)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Full-screen error state with a retry action.
public struct ErrorStateView: View {
    private let message: String
    private let retry: () -> Void

    public init(message: String, retry: @escaping () -> Void) {
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label("Something Went Wrong", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}
