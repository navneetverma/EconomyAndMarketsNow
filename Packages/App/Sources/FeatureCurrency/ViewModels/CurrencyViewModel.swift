//
//  CurrencyViewModel.swift
//  FeatureCurrency
//
//  Created by Navneet Verma on 12/8/26.
//

import Foundation
import Observation
import Shared

@Observable
public final class CurrencyViewModel {
    // MARK: Major pairs

    public private(set) var quotesState: LoadState<[CurrencyPairQuote]> = .idle
    public let pairs: [CurrencyPair]

    // MARK: Converter

    public var fromCurrency = "USD"
    public var toCurrency = "EUR"
    public var amount: Double = 100
    public private(set) var conversionState: LoadState<CurrencyConversion> = .idle

    private let service: any CurrencyServiceProtocol

    public init(service: any CurrencyServiceProtocol, pairs: [CurrencyPair] = CurrencyPair.majors) {
        self.service = service
        self.pairs = pairs
    }

    /// Loads quotes only when nothing is shown yet or the previous attempt failed.
    public func loadIfNeeded() async {
        guard quotesState.needsLoad else { return }
        await loadQuotes()
    }

    /// Fetches the previous close for every pair in parallel, preserving the display order.
    public func loadQuotes() async {
        if quotesState.value == nil { quotesState = .loading }
        do {
            let (service, pairs) = (service, pairs)
            let quotes = try await withThrowingTaskGroup(of: CurrencyPairQuote.self) { group in
                for pair in pairs {
                    group.addTask { try await service.previousClose(for: pair) }
                }
                var byID: [String: CurrencyPairQuote] = [:]
                for try await quote in group { byID[quote.id] = quote }
                return pairs.compactMap { byID[$0.id] }
            }
            quotesState = .loaded(quotes)
        } catch is CancellationError {
            return
        } catch {
            quotesState = .failed(LoadFailure(error))
        }
    }

    public var canConvert: Bool {
        amount > 0 && fromCurrency != toCurrency
    }

    public func convert() async {
        guard canConvert else { return }
        conversionState = .loading
        do {
            conversionState = .loaded(try await service.convert(amount: amount, from: fromCurrency, to: toCurrency))
        } catch is CancellationError {
            return
        } catch {
            conversionState = .failed(LoadFailure(error))
        }
    }

    public func swapCurrencies() {
        swap(&fromCurrency, &toCurrency)
        conversionState = .idle
    }
}
