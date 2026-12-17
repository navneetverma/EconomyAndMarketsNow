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
@Observable
public final class CryptoDetailViewModel {
    /// Number of calendar days of history to show.
    static let historyDays = 30

    public let asset: CryptoAsset
    public private(set) var state: LoadState<CryptoDetail> = .idle
    /// When the shown data was saved, if a live update failed and saved data is shown instead.
    public private(set) var savedDataDate: Date?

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
            let (service, ticker, days) = (service, asset.ticker, Self.historyDays)
            let (detail, savedAt) = try await StaleDataRecorder.recording {
                async let quote = service.quote(for: ticker)
                async let bars = service.dailyBars(for: ticker, days: days)
                return try await CryptoDetail(quote: quote, bars: bars.reversed())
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
