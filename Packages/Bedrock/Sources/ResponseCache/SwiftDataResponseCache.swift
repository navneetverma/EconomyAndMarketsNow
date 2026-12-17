//
//  SwiftDataResponseCache.swift
//  ResponseCache
//
//  Created by Navneet Verma on 12/12/26.
//

import Foundation
import os
import SwiftData

/// One stored response body.
@Model
final class CachedResponseRecord {
    @Attribute(.unique) var key: String
    /// Bodies can be large (market-wide daily summaries are 1–2 MB), so keep them out of the row.
    @Attribute(.externalStorage) var body: Data
    var storedAt: Date

    init(key: String, body: Data, storedAt: Date) {
        self.key = key
        self.body = body
        self.storedAt = storedAt
    }
}

/// A persistent `ResponseCaching` backed by SwiftData. All storage work runs on this actor.
@ModelActor
public actor SwiftDataResponseCache: ResponseCaching {
    private static let logger = Logger(subsystem: "ResponseCache", category: "SwiftData")

    /// Opens (or creates) the store.
    /// - Parameter inMemory: Keep the store in memory only, for tests and previews.
    /// - Parameter url: Where to keep the store on disk. Defaults to the Caches directory,
    ///   which the system may purge under storage pressure — fine for a cache.
    public static func make(
        inMemory: Bool = false,
        url: URL = URL.cachesDirectory.appending(path: "ResponseCache.store")
    ) throws -> SwiftDataResponseCache {
        let schema = Schema([CachedResponseRecord.self])
        let configuration = inMemory
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            : ModelConfiguration(schema: schema, url: url)
        let container = try ModelContainer(for: schema, configurations: configuration)
        return SwiftDataResponseCache(modelContainer: container)
    }

    public func entry(forKey key: String) -> CacheEntry? {
        do {
            return try record(forKey: key).map { CacheEntry(data: $0.body, storedAt: $0.storedAt) }
        } catch {
            Self.logger.error("Read failed: \(error.localizedDescription, privacy: .public)")
            return nil
        }
    }

    public func store(_ data: Data, forKey key: String, at date: Date) {
        do {
            if let existing = try record(forKey: key) {
                existing.body = data
                existing.storedAt = date
            } else {
                modelContext.insert(CachedResponseRecord(key: key, body: data, storedAt: date))
            }
            try modelContext.save()
        } catch {
            Self.logger.error("Write failed: \(error.localizedDescription, privacy: .public)")
            modelContext.rollback()
        }
    }

    public func removeEntries(olderThan date: Date) {
        do {
            try modelContext.delete(model: CachedResponseRecord.self, where: #Predicate { $0.storedAt < date })
            try modelContext.save()
        } catch {
            Self.logger.error("Prune failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func removeAll() {
        do {
            try modelContext.delete(model: CachedResponseRecord.self)
            try modelContext.save()
        } catch {
            Self.logger.error("Clear failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func record(forKey key: String) throws -> CachedResponseRecord? {
        var descriptor = FetchDescriptor<CachedResponseRecord>(predicate: #Predicate { $0.key == key })
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }
}
