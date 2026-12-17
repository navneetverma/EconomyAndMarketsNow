//
//  ResponseCaching.swift
//  ResponseCache
//
//  Created by Navneet Verma on 12/12/26.
//

import Foundation

/// A stored response body and when it was saved.
public struct CacheEntry: Sendable, Equatable {
    public let data: Data
    public let storedAt: Date

    public init(data: Data, storedAt: Date) {
        self.data = data
        self.storedAt = storedAt
    }
}

/// A key-value store for response bodies.
///
/// Implementations must never throw into callers: a cache that can't read or write
/// behaves like an empty cache, so a storage problem never breaks a request.
public protocol ResponseCaching: Sendable {
    func entry(forKey key: String) async -> CacheEntry?
    /// Inserts or replaces the entry for `key`.
    func store(_ data: Data, forKey key: String, at date: Date) async
    func removeEntries(olderThan date: Date) async
    func removeAll() async
}

/// A non-persistent cache for tests and previews.
public actor InMemoryResponseCache: ResponseCaching {
    private var entries: [String: CacheEntry] = [:]

    public init() {}

    public func entry(forKey key: String) -> CacheEntry? {
        entries[key]
    }

    public func store(_ data: Data, forKey key: String, at date: Date) {
        entries[key] = CacheEntry(data: data, storedAt: date)
    }

    public func removeEntries(olderThan date: Date) {
        entries = entries.filter { $0.value.storedAt >= date }
    }

    public func removeAll() {
        entries.removeAll()
    }

    /// Number of stored entries, for tests.
    public var count: Int { entries.count }
}
