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
        } placeholder: {
            ObservationListPlaceholder(monthly: dataset.isMonthly)
        }
        .navigationTitle(Text(dataset.title))
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}

/// Rows shaped like a dataset's observations — date on the leading side, a headline figure
/// with its caption on the trailing side, and a disclosure chevron — shown while loading.
private struct ObservationListPlaceholder: View {
    let monthly: Bool

    var body: some View {
        List {
            ForEach(0..<12, id: \.self) { _ in
                NavigationLink {
                    EmptyView()
                } label: {
                    HStack {
                        Text(verbatim: monthly ? "Dec 2026" : "Dec 00, 2026")
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(verbatim: "0.00%")
                                .font(.body.weight(.semibold))
                            Text(verbatim: "Headline value")
                                .font(.caption)
                        }
                    }
                    .skeleton()
                }
                .disabled(true)
            }
        }
    }
}
