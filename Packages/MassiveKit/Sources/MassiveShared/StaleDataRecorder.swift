//
//  StaleDataRecorder.swift
//  MassiveShared
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation

/// Reports, back to whoever started a load, that saved data was shown because a live request failed.
///
/// The caching client calls `record(_:)` when it falls back to a saved response. A ViewModel wraps its
/// load in `recording { }` and receives the save date, without any service in between having to
/// pass it along. The recorder is a task-local value, so requests made from `async let` and task-group
/// children are captured too.
public final class StaleDataRecorder: @unchecked Sendable {
    @TaskLocal private static var current: StaleDataRecorder?

    private let lock = NSLock()
    private var oldest: Date?

    private init() {}

    /// Runs `body`, returning its result and the save date of the oldest fallback response it used, if any.
    /// Runs on the caller's actor, so a ViewModel can pass a main-actor closure.
    nonisolated(nonsending)
    public static func recording<T>(_ body: () async throws -> T) async rethrows -> (value: T, savedAt: Date?) {
        let recorder = StaleDataRecorder()
        let value = try await $current.withValue(recorder) {
            try await body()
        }
        return (value, recorder.savedAt)
    }

    /// Notes that a response saved at `date` was used instead of live data. No-op outside `recording`.
    public static func record(_ date: Date) {
        current?.add(date)
    }

    private var savedAt: Date? {
        lock.withLock { oldest }
    }

    private func add(_ date: Date) {
        lock.withLock {
            oldest = min(oldest ?? date, date)
        }
    }
}
