//
//  StocksViewModel.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/6/26.
//

import Foundation
import Observation
import Shared

/// The watchlist: equities, their quotes, and search filtering.
@Observable
public final class StocksViewModel {
    public let watchlist: [Equity]
    /// Quotes keyed by ticker.
    public private(set) var quotesState: LoadState<[String: StockQuote]> = .idle
    /// Text in the search field.
    public var searchText = ""

    private let service: any StocksServiceProtocol

    public init(service: any StocksServiceProtocol, watchlist: [Equity] = Watchlist.default) {
        self.service = service
        self.watchlist = watchlist
    }

    /// Watchlist entries whose symbol or company name matches the search text.
    public var filteredEquities: [Equity] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return watchlist }
        return watchlist.filter { equity in
            equity.ticker.localizedStandardContains(query)
                || (equity.name?.localizedStandardContains(query) ?? false)
        }
    }

    /// A symbol to look up outside the watchlist: the search text, when it looks like
    /// a ticker and doesn't exactly match one already listed.
    public var lookupSymbol: String? {
        let symbol = searchText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard (1...6).contains(symbol.count),
              symbol.allSatisfy({ ($0.isLetter && $0.isASCII) || $0 == "." }),
              !watchlist.contains(where: { $0.ticker == symbol })
        else { return nil }
        return symbol
    }

    public func quote(for equity: Equity) -> StockQuote? {
        quotesState.value?[equity.ticker]
    }

    /// `true` until the first quotes arrive, including before loading has started,
    /// so the list never flashes empty prices on launch.
    public var isLoadingQuotes: Bool {
        quotesState == .idle || quotesState == .loading
    }

    /// `true` when quotes can't load because no API key is stored.
    public var needsAPIKey: Bool {
        quotesState == .failed(.missingAPIKey)
    }

    /// A user-facing message when quotes failed for any reason other than a missing key.
    public var errorMessage: String? {
        guard case .failed(let failure) = quotesState, case .message(let message) = failure else { return nil }
        return message
    }

    /// `true` when the quotes are end-of-day prices rather than live snapshots.
    public var showsPreviousClose: Bool {
        quotesState.value?.values.contains(where: \.isPreviousClose) ?? false
    }

    /// Loads only when nothing is shown yet or the previous attempt failed.
    public func loadIfNeeded() async {
        guard quotesState.needsLoad else { return }
        await load()
    }

    public func load() async {
        if quotesState.value == nil { quotesState = .loading }
        do {
            quotesState = .loaded(try await service.quotes(for: watchlist.map(\.ticker)))
        } catch is CancellationError {
            return
        } catch {
            quotesState = .failed(LoadFailure(error))
        }
    }
}
