//
//  StockDetailViewModel.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import Foundation
import MarketUI
import MassiveShared
import Observation
import Shared

/// One equity's quote and recent price history.
///
/// The quote and the history load independently: if only the history fails (e.g. rate limited
/// with nothing saved), the quote is still shown with a note in place of the chart.
@Observable
public final class StockDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let equity: Equity
    public private(set) var state: LoadState<StockDetail> = .idle

    private let service: any StocksServiceProtocol
    /// The quote the watchlist already shows for this equity, if any.
    private let knownQuote: StockQuote?

    public init(equity: Equity, service: any StocksServiceProtocol, knownQuote: StockQuote? = nil) {
        self.equity = equity
        self.service = service
        self.knownQuote = knownQuote
    }

    /// Loads only when nothing is shown yet or the previous attempt failed.
    public func loadIfNeeded() async {
        guard state.needsLoad else { return }
        await load()
    }

    public func load() async {
        if state.value == nil { state = .loading }
        async let quoteResult = loadQuote()
        async let barsResult = capturingResult {
            try await self.service.dailyBars(for: self.equity.ticker, days: Self.historyDays)
        }
        let (quote, bars) = await (quoteResult, barsResult)

        switch quote {
        case .failure(let error):
            if error is CancellationError { return }
            state = .failed(LoadFailure(error))
        case .success(let quote):
            switch bars {
            case .success(let bars):
                state = .loaded(StockDetail(quote: quote, bars: bars.reversed()))
            case .failure(let error):
                if error is CancellationError { return }
                state = .loaded(StockDetail(quote: quote, bars: [], historyError: LoadFailure(error).message))
            }
        }
    }

    /// The quote to show. An end-of-day quote from the watchlist is exactly what the detail request
    /// would return, so it's reused to save a request against the plan's rate limit. Otherwise the
    /// quote is fetched, falling back to the watchlist's quote if the request fails temporarily.
    private func loadQuote() async -> Result<StockQuote, any Error> {
        if let knownQuote, knownQuote.isPreviousClose { return .success(knownQuote) }
        let result = await capturingResult { try await self.service.quote(for: self.equity.ticker) }
        if case .failure(let error as NetworkError) = result, error.isTemporary, let knownQuote {
            return .success(knownQuote)
        }
        return result
    }
}
