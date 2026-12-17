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
                if let savedAt = viewModel.savedDataDate {
                    SavedDataNote(date: savedAt)
                }
                ConverterSection(viewModel: viewModel)
                MajorPairsSection(quotes: quotes)
            }
            .refreshable { await viewModel.loadQuotes() }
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
            if let savedAt = viewModel.conversionSavedDate, viewModel.conversionState.value != nil {
                SavedDataNote(date: savedAt)
            }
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
            ProgressView()
        case .loaded(let conversion):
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

private struct MajorPairsSection: View {
    let quotes: [CurrencyPairQuote]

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
            }
        } header: {
            Text("Major Pairs")
        } footer: {
            Text("Previous session close.")
        }
    }
}

#Preview("Loaded") {
    NavigationStack {
        CurrencyRootView(service: MockCurrencyService())
    }
}
