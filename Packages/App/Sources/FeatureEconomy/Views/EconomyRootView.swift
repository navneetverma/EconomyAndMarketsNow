//
//  EconomyRootView.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import DesignSystem
import Shared
import SwiftUI

/// Entry point of the Economic Data tab: one row per dataset.
public struct EconomyRootView: View {
    @State private var viewModel: EconomyViewModel

    public init(service: any EconomyServiceProtocol) {
        _viewModel = State(initialValue: EconomyViewModel(service: service))
    }

    public var body: some View {
        List(EconomicDataset.allCases) { dataset in
            NavigationLink(value: dataset) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dataset.title)
                        Text(dataset.summary)
                            .font(.caption)
                            .foregroundStyle(.detailText)
                    }
                } icon: {
                    Image(systemName: dataset.systemImage)
                }
            }
        }
        .navigationTitle("Economic Data")
        .navigationDestination(for: EconomicDataset.self) { dataset in
            destination(for: dataset)
        }
    }

    @ViewBuilder
    private func destination(for dataset: EconomicDataset) -> some View {
        switch dataset {
        case .treasuryYields:
            ObservationListView(dataset: dataset, viewModel: viewModel.treasuryYields) { curve in
                HeadlineValue("10-Year", value: curve.rate(for: "10Y")?.percentFormatted())
            } detail: { curve in
                TreasuryYieldDetailView(curve: curve)
            }
        case .inflation:
            ObservationListView(dataset: dataset, viewModel: viewModel.inflation) { reading in
                HeadlineValue("CPI YoY", value: reading.cpiYearOverYear?.percentFormatted())
            } detail: { reading in
                InflationDetailView(reading: reading)
            }
        case .inflationExpectations:
            ObservationListView(dataset: dataset, viewModel: viewModel.inflationExpectations) { reading in
                HeadlineValue("10-Year Breakeven", value: reading.market10Year?.percentFormatted())
            } detail: { reading in
                InflationExpectationsDetailView(reading: reading)
            }
        case .laborMarket:
            ObservationListView(dataset: dataset, viewModel: viewModel.laborMarket) { reading in
                HeadlineValue("Unemployment", value: reading.unemploymentRate?.percentFormatted(fractionDigits: 1))
            } detail: { reading in
                LaborMarketDetailView(reading: reading)
            }
        case .fundingConditions:
            ObservationListView(dataset: dataset, viewModel: viewModel.fundingConditions) { reading in
                HeadlineValue("SOFR", value: reading.sofr.rate?.percentFormatted())
            } detail: { reading in
                FundingConditionsDetailView(reading: reading)
            }
        }
    }
}

#Preview("Datasets") {
    NavigationStack {
        EconomyRootView(service: MockEconomyService())
    }
}

#Preview("Funding Conditions List") {
    NavigationStack {
        ObservationListView(
            dataset: .fundingConditions,
            viewModel: DatasetViewModel { EconomySamples.fundingConditions }
        ) { reading in
            HeadlineValue("SOFR", value: reading.sofr.rate?.percentFormatted())
        } detail: { reading in
            FundingConditionsDetailView(reading: reading)
        }
    }
}
