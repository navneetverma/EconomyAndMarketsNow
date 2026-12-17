//
//  FundingConditionsDetailView.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Shared
import SwiftUI

/// One day of U.S. overnight funding conditions.
struct FundingConditionsDetailView: View {
    let reading: FundingConditionsReading

    private var targetRange: String? {
        guard let lower = reading.fedFundsTargetLower, let upper = reading.fedFundsTargetUpper else { return nil }
        return "\(lower.percentFormatted()) – \(upper.percentFormatted())"
    }

    var body: some View {
        List {
            Section("Fed Policy") {
                MetricRow("Fed Funds Target Range", value: targetRange)
                MetricRow("Effective Fed Funds Rate", value: reading.effectiveFedFundsRate?.percentFormatted())
                MetricRow("Fed Funds Volume", value: reading.effectiveFedFundsVolume?.billionsOfDollarsFormatted())
                MetricRow("Interest on Reserve Balances", value: reading.interestOnReserveBalances?.percentFormatted())
            }

            ReferenceRateSection(
                title: "SOFR",
                footer: "Secured Overnight Financing Rate: the cost of overnight borrowing against Treasury collateral.",
                rate: reading.sofr
            )
            ReferenceRateSection(
                title: "OBFR",
                footer: "Overnight Bank Funding Rate: unsecured wholesale overnight bank borrowing.",
                rate: reading.obfr
            )
            ReferenceRateSection(
                title: "TGCR",
                footer: "Tri-Party General Collateral Rate: overnight tri-party repo against Treasury collateral.",
                rate: reading.tgcr
            )

            Section("NY Fed Overnight Operations") {
                MetricRow("Repo (Treasury Collateral)", value: reading.overnightRepoAmount?.billionsOfDollarsFormatted())
                MetricRow("Reverse Repo (Treasury Collateral)", value: reading.overnightReverseRepoAmount?.billionsOfDollarsFormatted())
            }

            Section {
                MetricRow("Financial", value: reading.financialCommercialPaper90Day?.percentFormatted())
                MetricRow("Nonfinancial", value: reading.nonfinancialCommercialPaper90Day?.percentFormatted())
            } header: {
                Text("90-Day AA Commercial Paper")
            } footer: {
                Text("Rates are quoted on a discount basis.")
            }
        }
    }
}

/// A reference rate with its 25th–75th percentile range and volume.
private struct ReferenceRateSection: View {
    let title: LocalizedStringKey
    let footer: LocalizedStringKey
    let rate: FundingConditionsReading.ReferenceRate

    private var percentileRange: String? {
        guard let low = rate.percentile25, let high = rate.percentile75 else { return nil }
        return "\(low.percentFormatted()) – \(high.percentFormatted())"
    }

    var body: some View {
        Section {
            MetricRow("Rate", value: rate.rate?.percentFormatted())
            MetricRow("25th–75th Percentile", value: percentileRange)
            MetricRow("Volume", value: rate.volume?.billionsOfDollarsFormatted())
        } header: {
            Text(title)
        } footer: {
            Text(footer)
        }
    }
}

#Preview {
    NavigationStack {
        FundingConditionsDetailView(reading: EconomySamples.fundingConditions[0])
    }
}
