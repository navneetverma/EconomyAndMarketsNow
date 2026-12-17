//
//  DatasetViewModel.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Foundation
import MassiveShared
import Observation
import Shared

/// Loads and holds the observations of one economic dataset, newest first.
@Observable
public final class DatasetViewModel<Item: EconomicObservation> {
    public private(set) var state: LoadState<[Item]> = .idle
    /// When the shown data was saved, if a live update failed and saved data is shown instead.
    public private(set) var savedDataDate: Date?

    private let fetch: @Sendable () async throws -> [Item]

    public init(fetch: @escaping @Sendable () async throws -> [Item]) {
        self.fetch = fetch
    }

    /// Loads only when nothing is shown yet or the previous attempt failed,
    /// so revisiting a list doesn't spend another request.
    public func loadIfNeeded() async {
        guard state.needsLoad else { return }
        await load()
    }

    public func load() async {
        if state.value == nil { state = .loading }
        do {
            let (items, savedAt) = try await StaleDataRecorder.recording { try await fetch() }
            state = .loaded(items)
            savedDataDate = savedAt
        } catch is CancellationError {
            return
        } catch {
            state = .failed(LoadFailure(error))
        }
    }
}
