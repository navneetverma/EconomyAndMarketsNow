//
//  ObservationListView.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import DesignSystem
import Shared
import SwiftUI

/// The list screen for one dataset: observations newest first, each row
/// showing its date and a key figure, and opening a detail screen on tap.
struct ObservationListView<Item: EconomicObservation, Headline: View, Detail: View>: View {
    let dataset: EconomicDataset
    let viewModel: DatasetViewModel<Item>
    @ViewBuilder let headline: (Item) -> Headline
    @ViewBuilder let detail: (Item) -> Detail

    @Environment(\.apiKeyRevision) private var apiKeyRevision

    var body: some View {
        LoadStateView(viewModel.state, retry: { await viewModel.load() }) { items in
            List {
                if let savedAt = viewModel.savedDataDate {
                    SavedDataNote(date: savedAt)
                }
                if items.isEmpty {
                    ContentUnavailableView("No Observations", systemImage: dataset.systemImage)
                }
                ForEach(items) { item in
                    NavigationLink {
                        detail(item)
                            .navigationTitle(EconomyDateFormat.string(for: item.date, monthly: dataset.isMonthly))
                    } label: {
                        HStack {
                            Text(EconomyDateFormat.string(for: item.date, monthly: dataset.isMonthly))
                            Spacer()
                            headline(item)
                        }
                    }
                }
            }
            .refreshable { await viewModel.load() }
        }
        .navigationTitle(Text(dataset.title))
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}
