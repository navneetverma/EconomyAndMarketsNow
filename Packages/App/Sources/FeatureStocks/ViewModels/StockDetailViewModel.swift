//
//  StockDetailViewModel.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import Foundation
import MarketUI
import Observation
import Shared

/// One equity's quote and recent price history.
@Observable
public final class StockDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let equity: Equity
    public private(set) var state: LoadState<StockDetail> = .idle

    private let service: any StocksServiceProtocol

    public init(equity: Equity, service: any StocksServiceProtocol) {
        self.equity = equity
        self.service = service
    }

    /// Loads only when nothing is shown yet or the previous attempt failed.
    public func loadIfNeeded() async {
        guard state.needsLoad else { return }
        await load()
    }

    public func load() async {
        if state.value == nil { state = .loading }
        do {
            async let quote = service.quote(for: equity.ticker)
            async let bars = service.dailyBars(for: equity.ticker, days: Self.historyDays)
            state = .loaded(try await StockDetail(quote: quote, bars: bars.reversed()))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(LoadFailure(error))
        }
    }
}
