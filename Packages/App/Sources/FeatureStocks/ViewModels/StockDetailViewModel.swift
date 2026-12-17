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
@Observable
public final class StockDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let equity: Equity
    public private(set) var state: LoadState<StockDetail> = .idle
    /// When the shown data was saved, if a live update failed and saved data is shown instead.
    public private(set) var savedDataDate: Date?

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
            let (service, ticker, days) = (service, equity.ticker, Self.historyDays)
            let (detail, savedAt) = try await StaleDataRecorder.recording {
                async let quote = service.quote(for: ticker)
                async let bars = service.dailyBars(for: ticker, days: days)
                return try await StockDetail(quote: quote, bars: bars.reversed())
            }
            state = .loaded(detail)
            savedDataDate = savedAt
        } catch is CancellationError {
            return
        } catch {
            state = .failed(LoadFailure(error))
        }
    }
}
