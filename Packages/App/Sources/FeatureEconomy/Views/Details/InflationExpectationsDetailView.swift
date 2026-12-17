//
//  InflationExpectationsDetailView.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Shared
import SwiftUI

/// Market-implied and model-based inflation expectations for one day.
struct InflationExpectationsDetailView: View {
    let reading: InflationExpectationsReading

    private var hasModelEstimates: Bool {
        [reading.model1Year, reading.model5Year, reading.model10Year, reading.model30Year].contains { $0 != nil }
    }

    var body: some View {
        List {
            Section {
                MetricRow("5-Year", value: reading.market5Year?.percentFormatted())
                MetricRow("10-Year", value: reading.market10Year?.percentFormatted())
                MetricRow("5-Year, 5-Year Forward", value: reading.forward5Year5Year?.percentFormatted())
            } header: {
                Text("Market-Implied (Breakeven)")
            } footer: {
                Text("The spread between nominal Treasury and TIPS yields. The forward rate is expected average inflation over the five years starting five years from now.")
            }

            Section {
                MetricRow("1-Year", value: reading.model1Year?.percentFormatted())
                MetricRow("5-Year", value: reading.model5Year?.percentFormatted())
                MetricRow("10-Year", value: reading.model10Year?.percentFormatted())
                MetricRow("30-Year", value: reading.model30Year?.percentFormatted())
            } header: {
                Text("Cleveland Fed Model")
            } footer: {
                if hasModelEstimates {
                    Text("Based on Treasury yields, inflation data, swaps and surveys.")
                } else {
                    Text("Model estimates are published monthly and aren't available for this day.")
                }
            }
        }
    }
}

#Preview("Market Only") {
    NavigationStack {
        InflationExpectationsDetailView(reading: EconomySamples.inflationExpectations[0])
    }
}

#Preview("With Model") {
    NavigationStack {
        InflationExpectationsDetailView(reading: EconomySamples.inflationExpectations[4])
    }
}
