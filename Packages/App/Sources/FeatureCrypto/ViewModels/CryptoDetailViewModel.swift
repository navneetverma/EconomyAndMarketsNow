//
//  CryptoDetailViewModel.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import Observation
import Shared

/// One crypto asset's quote and recent price history.
@Observable
public final class CryptoDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let asset: CryptoAsset
    public private(set) var state: LoadState<CryptoDetail> = .idle

    private let service: any CryptoServiceProtocol

    public init(asset: CryptoAsset, service: any CryptoServiceProtocol) {
        self.asset = asset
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
            async let quote = service.quote(for: asset.ticker)
            async let bars = service.dailyBars(for: asset.ticker, days: Self.historyDays)
            state = .loaded(try await CryptoDetail(quote: quote, bars: bars.reversed()))
        } catch is CancellationError {
            return
        } catch {
            state = .failed(LoadFailure(error))
        }
    }
}
