//
//  LaborMarketDetailView.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Shared
import SwiftUI

/// Labor market indicators for one month.
struct LaborMarketDetailView: View {
    let reading: LaborMarketReading

    var body: some View {
        List {
            Section("Employment") {
                MetricRow("Unemployment Rate", value: reading.unemploymentRate?.percentFormatted(fractionDigits: 1))
                MetricRow("Labor Force Participation", value: reading.participationRate?.percentFormatted(fractionDigits: 1))
            }

            Section {
                MetricRow("Average Hourly Earnings", value: reading.averageHourlyEarnings?.dollarsFormatted())
                // Reported in thousands.
                MetricRow("Job Openings", value: reading.jobOpenings.map { ($0 * 1_000).compactFormatted() })
            } header: {
                Text("Wages & Openings")
            } footer: {
                if reading.jobOpenings == nil {
                    Text("Job openings are published about a month after the other indicators.")
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        LaborMarketDetailView(reading: EconomySamples.laborMarket[1])
    }
}
