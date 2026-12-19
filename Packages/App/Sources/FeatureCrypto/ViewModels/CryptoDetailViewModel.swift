//
//  CryptoDetailViewModel.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import MassiveShared
import Observation
import Shared

/// One crypto asset's quote and recent price history.
///
/// The quote and the history load independently: if only the history fails (e.g. rate limited
/// with nothing saved), the quote is still shown with a note in place of the chart.
@Observable
public final class CryptoDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let asset: CryptoAsset
    public private(set) var state: LoadState<CryptoDetail> = .idle

    private let service: any CryptoServiceProtocol
    /// The quote the watchlist already shows for this asset, if any.
    private let knownQuote: CryptoQuote?

    public init(asset: CryptoAsset, service: any CryptoServiceProtocol, knownQuote: CryptoQuote? = nil) {
        self.asset = asset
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
            try await self.service.dailyBars(for: self.asset.ticker, days: Self.historyDays)
        }
        let (quote, bars) = await (quoteResult, barsResult)

        switch quote {
        case .failure(let error):
            if error is CancellationError { return }
            state = .failed(LoadFailure(error))
        case .success(let quote):
            switch bars {
            case .success(let bars):
                state = .loaded(CryptoDetail(quote: quote, bars: bars.reversed()))
            case .failure(let error):
                if error is CancellationError { return }
                state = .loaded(CryptoDetail(quote: quote, bars: [], historyError: LoadFailure(error).message))
            }
        }
    }

    /// The quote to show. An end-of-day quote from the watchlist is exactly what the detail request
    /// would return, so it's reused to save a request against the plan's rate limit. Otherwise the
    /// quote is fetched, falling back to the watchlist's quote if the request fails temporarily.
    private func loadQuote() async -> Result<CryptoQuote, any Error> {
        if let knownQuote, knownQuote.isEndOfDay { return .success(knownQuote) }
        let result = await capturingResult { try await self.service.quote(for: self.asset.ticker) }
        if case .failure(let error as NetworkError) = result, error.isTemporary, let knownQuote {
            return .success(knownQuote)
        }
        return result
    }
}
