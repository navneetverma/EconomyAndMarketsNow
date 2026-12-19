//
//  SnapshotAvailability.swift
//  MarketUI
//
//  Created by Navneet Verma on 12/18/26.
//

import Synchronization

/// Remembers whether the API plan allows live snapshots. After the first 403 the services stop
/// asking, so free plans don't spend part of their small request quota on a call that always fails.
/// Resets on relaunch, so a plan upgrade takes effect next time the app starts.
nonisolated public final class SnapshotAvailability: Sendable {
    private let isUnavailable = Mutex(false)

    public init() {}

    public var isAvailable: Bool {
        isUnavailable.withLock { !$0 }
    }

    public func markUnavailable() {
        isUnavailable.withLock { $0 = true }
    }
}
