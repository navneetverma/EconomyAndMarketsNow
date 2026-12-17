//
//  TrendLineChart.swift
//  DesignSystem
//
//  Created by Navneet Verma on 12/16/26.
//

import Charts
import SwiftUI

/// One point in a `TrendLineChart`.
public struct TrendChartPoint: Identifiable, Hashable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let value: Double

    public init(date: Date, value: Double) {
        self.date = date
        self.value = value
    }
}

/// A line chart with a soft gradient fill underneath, for any value over time.
///
/// By default the line is green when the series ends higher than it started and red when it
/// ends lower, which suits prices and rates. Pass `color` to use a fixed color instead.
public struct TrendLineChart: View {
    private let points: [TrendChartPoint]
    private let color: Color?
    private let height: CGFloat
    private let xAxisStride: Calendar.Component?
    private let dayTimeZone: TimeZone?
    private let valueLabel: (Double) -> String

    /// - Parameters:
    ///   - points: The series, in any order.
    ///   - color: A fixed line color. `nil` colors the line by the overall trend.
    ///   - height: The chart's height.
    ///   - xAxisStride: Spacing of x-axis labels, e.g. `.weekOfYear`. `nil` lets Charts decide.
    ///   - dayTimeZone: For daily series whose dates mark a calendar day in this time zone (e.g. UTC),
    ///     each point is plotted at local noon of that day, so axis labels show the right day everywhere.
    ///     `nil` plots dates as they are.
    ///   - valueLabel: Formats a value for VoiceOver.
    public init(
        points: [TrendChartPoint],
        color: Color? = nil,
        height: CGFloat = 180,
        xAxisStride: Calendar.Component? = nil,
        dayTimeZone: TimeZone? = nil,
        valueLabel: @escaping (Double) -> String = { $0.formatted() }
    ) {
        self.points = points.sorted { $0.date < $1.date }
        self.color = color
        self.height = height
        self.xAxisStride = xAxisStride
        self.dayTimeZone = dayTimeZone
        self.valueLabel = valueLabel
    }

    private var lineColor: Color {
        if let color { return color }
        guard let first = points.first, let last = points.last else { return MarketColor.flat }
        return MarketColor.forChange(last.value - first.value)
    }

    private var lowestValue: Double {
        points.map(\.value).min() ?? 0
    }

    private func plotDate(for point: TrendChartPoint) -> Date {
        guard let dayTimeZone else { return point.date }
        var dayCalendar = Calendar(identifier: .gregorian)
        dayCalendar.timeZone = dayTimeZone
        var parts = dayCalendar.dateComponents([.year, .month, .day], from: point.date)
        parts.hour = 12
        return Calendar.current.date(from: parts) ?? point.date
    }

    public var body: some View {
        let lineColor = lineColor
        Chart(points) { point in
            AreaMark(
                x: .value("Date", plotDate(for: point)),
                yStart: .value("Minimum", lowestValue),
                yEnd: .value("Value", point.value)
            )
            .foregroundStyle(
                LinearGradient(colors: [lineColor.opacity(0.25), lineColor.opacity(0)], startPoint: .top, endPoint: .bottom)
            )
            LineMark(x: .value("Date", plotDate(for: point)), y: .value("Value", point.value))
                .foregroundStyle(lineColor)
                .lineStyle(StrokeStyle(lineWidth: 2))
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartXAxis {
            if let xAxisStride {
                AxisMarks(values: .stride(by: xAxisStride)) {
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                }
            } else {
                AxisMarks()
            }
        }
        .frame(height: height)
        .padding(.vertical, Spacing.small)
        .accessibilityElement()
        .accessibilityLabel(Text("Chart"))
        .accessibilityValue(Text(accessibilitySummary))
    }

    private var accessibilitySummary: String {
        guard let first = points.first, let last = points.last else { return "" }
        return String(localized: "From \(valueLabel(first.value)) to \(valueLabel(last.value))")
    }
}

#Preview("Rising") {
    let start = Date(timeIntervalSince1970: 1_765_065_600)
    TrendLineChart(
        points: (0..<30).map { TrendChartPoint(date: start + Double($0) * 86_400, value: 100 + Double($0) + sin(Double($0)) * 3) },
        xAxisStride: .weekOfYear,
        dayTimeZone: .gmt
    )
    .padding()
}

#Preview("Falling, fixed color") {
    let start = Date(timeIntervalSince1970: 1_765_065_600)
    TrendLineChart(
        points: (0..<12).map { TrendChartPoint(date: start + Double($0) * 2_629_800, value: 4.5 - Double($0) * 0.1) },
        color: .blue,
        height: 140
    )
    .padding()
}
