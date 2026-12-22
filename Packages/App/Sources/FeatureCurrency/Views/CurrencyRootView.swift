//
//  CurrencyRootView.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import DesignSystem
import Shared
import SwiftUI

/// Entry point of the Currency tab.
public struct CurrencyRootView: View {
    @State private var viewModel: CurrencyViewModel
    @Environment(\.apiKeyRevision) private var apiKeyRevision

    public init(service: any CurrencyServiceProtocol) {
        _viewModel = State(initialValue: CurrencyViewModel(service: service))
    }

    public var body: some View {
        LoadStateView(viewModel.quotesState, retry: { await viewModel.loadQuotes() }) { quotes in
            List {
                ConverterSection(viewModel: viewModel)
                MajorPairsSection(quotes: quotes)
            }
            .refreshable { await viewModel.loadQuotes() }
        } placeholder: {
            // The converter works independently of the pair quotes, so it stays usable.
            List {
                ConverterSection(viewModel: viewModel)
                MajorPairsSection(quotes: MajorPairsSection.placeholderQuotes, isPlaceholder: true)
            }
        }
        .navigationTitle("Currency")
        .task(id: apiKeyRevision) { await viewModel.loadIfNeeded() }
    }
}

private struct ConverterSection: View {
    @Bindable var viewModel: CurrencyViewModel

    var body: some View {
        Section("Converter") {
            TextField("Amount", value: $viewModel.amount, format: .number)
                #if os(iOS)
                .keyboardType(.decimalPad)
                #endif

            HStack {
                CurrencyPicker(title: "From", selection: $viewModel.fromCurrency)
                Button {
                    viewModel.swapCurrencies()
                } label: {
                    Label("Swap Currencies", systemImage: "arrow.left.arrow.right")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.borderless)
                CurrencyPicker(title: "To", selection: $viewModel.toCurrency)
            }

            Button("Convert") {
                Task { await viewModel.convert() }
            }
            .disabled(!viewModel.canConvert)

            ConversionResult(state: viewModel.conversionState)
        }
    }
}

private struct CurrencyPicker: View {
    let title: LocalizedStringKey
    @Binding var selection: String

    var body: some View {
        Picker(title, selection: $selection) {
            ForEach(SupportedCurrencies.codes, id: \.self) { code in
                Text(verbatim: code).tag(code)
            }
        }
    }
}

private struct ConversionResult: View {
    let state: LoadState<CurrencyConversion>

    var body: some View {
        switch state {
        case .idle:
            EmptyView()
        case .loading:
            ConversionSummary(conversion: ConversionSummary.placeholder)
                .skeleton()
                .overlay {
                    Color.clear
                        .accessibilityElement()
                        .accessibilityLabel(Text("Converting"))
                }
        case .loaded(let conversion):
            ConversionSummary(conversion: conversion)
        case .failed(let failure):
            switch failure {
            case .missingAPIKey:
                Text("Add your API key to convert currencies.")
                    .foregroundStyle(.detailText)
            case .message(let message):
                Text(message)
                    .foregroundStyle(.red)
            }
        }
    }
}

private struct ConversionSummary: View {
    /// Sample values for the loading skeleton.
    static let placeholder = CurrencyConversion(from: "USD", to: "EUR", amount: 100, rate: 1, quotedAt: nil)

    let conversion: CurrencyConversion

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            Text("\(conversion.amount.priceFormatted()) \(conversion.from) =")
                .foregroundStyle(.detailText)
            Text("\(conversion.converted.priceFormatted(fractionDigits: 4)) \(conversion.to)")
                .font(.title2.weight(.semibold))
                .monospacedDigit()
            Text("1 \(conversion.from) = \(conversion.rate.priceFormatted(fractionDigits: conversion.rate >= 1 ? 4 : 6)) \(conversion.to)")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(.detailText)
        }
    }
}

private struct MajorPairsSection: View {
    /// One sample row per major pair for the loading skeleton.
    static let placeholderQuotes = CurrencyPair.majors.map {
        CurrencyPairQuote(pair: $0, close: 1, open: 1, date: .distantPast)
    }

    let quotes: [CurrencyPairQuote]
    var isPlaceholder = false

    var body: some View {
        Section {
            ForEach(quotes) { quote in
                HStack {
                    Text(verbatim: quote.pair.displayName)
                        .font(.headline)
                    Spacer()
                    Text(quote.close.priceFormatted(fractionDigits: quote.pair.quote == "JPY" ? 3 : 5))
                        .monospacedDigit()
                    ChangeBadge(percent: quote.changePercent)
                }
                .skeleton(isPlaceholder)
            }
        } header: {
            Text("Major Pairs")
        } footer: {
            Text("Previous session close.")
        }
    }
}

#Preview("Loading") {
    NavigationStack {
        List {
            MajorPairsSection(quotes: MajorPairsSection.placeholderQuotes, isPlaceholder: true)
        }
        .navigationTitle("Currency")
    }
}

#Preview("Loaded") {
    NavigationStack {
        CurrencyRootView(service: MockCurrencyService())
    }
}
