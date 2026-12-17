//
//  TreasuryAndInflationDetailViews.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Shared
import SwiftUI

/// All maturities of one day's Treasury yield curve, plus the common curve spreads.
struct TreasuryYieldDetailView: View {
    let curve: YieldCurve

    var body: some View {
        List {
            Section("Yield Curve") {
                ForEach(curve.points) { point in
                    MetricRow(LocalizedStringKey(point.maturity), value: point.rate.percentFormatted())
                }
            }

            Section {
                MetricRow("10Y – 2Y", value: spread(long: "10Y", short: "2Y"))
                MetricRow("10Y – 3M", value: spread(long: "10Y", short: "3M"))
            } header: {
                Text("Spreads")
            } footer: {
                Text("A negative spread means the curve is inverted.")
            }
        }
    }

    private func spread(long: String, short: String) -> String? {
        guard let longRate = curve.rate(for: long), let shortRate = curve.rate(for: short) else { return nil }
        return (longRate - shortRate).basisPointsFormatted()
    }
}

/// CPI and PCE figures for one month.
struct InflationDetailView: View {
    let reading: InflationReading

    var body: some View {
        List {
            Section {
                MetricRow("CPI, Year over Year", value: reading.cpiYearOverYear?.percentFormatted())
                MetricRow("CPI Index", value: reading.cpi?.priceFormatted(fractionDigits: 3))
                MetricRow("Core CPI Index", value: reading.cpiCore?.priceFormatted(fractionDigits: 3))
            } header: {
                Text("Consumer Price Index")
            } footer: {
                Text("Core excludes food and energy.")
            }

            Section("Personal Consumption Expenditures") {
                MetricRow("PCE Price Index", value: reading.pce?.priceFormatted(fractionDigits: 3))
                MetricRow("Core PCE Price Index", value: reading.pceCore?.priceFormatted(fractionDigits: 3))
                MetricRow("Consumer Spending", value: reading.pceSpending?.billionsOfDollarsFormatted())
            }
        }
    }
}

#Preview("Treasury Yields") {
    NavigationStack {
        TreasuryYieldDetailView(curve: EconomySamples.yieldCurves[0])
    }
}

#Preview("Inflation") {
    NavigationStack {
        InflationDetailView(reading: EconomySamples.inflation[0])
    }
}
