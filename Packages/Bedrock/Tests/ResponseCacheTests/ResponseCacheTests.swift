//
//  ResponseCacheTests.swift
//  ResponseCacheTests
//
//  Created by Navneet Verma on 12/12/26.
//

import Foundation
import Testing
@testable import ResponseCache

/// Runs the same behavior checks against every `ResponseCaching` implementation.
struct ResponseCacheTests {
    static func makeCaches() throws -> [any ResponseCaching] {
        [try SwiftDataResponseCache.make(inMemory: true), InMemoryResponseCache()]
    }

    private let t0 = Date(timeIntervalSince1970: 1_765_929_600)

    @Test(arguments: try makeCaches())
    func storeAndRead(cache: any ResponseCaching) async {
        #expect(await cache.entry(forKey: "a") == nil)
        await cache.store(Data("one".utf8), forKey: "a", at: t0)
        #expect(await cache.entry(forKey: "a") == CacheEntry(data: Data("one".utf8), storedAt: t0))
    }

    @Test(arguments: try makeCaches())
    func storeReplacesExistingEntry(cache: any ResponseCaching) async {
        await cache.store(Data("one".utf8), forKey: "a", at: t0)
        await cache.store(Data("two".utf8), forKey: "a", at: t0.addingTimeInterval(60))
        let entry = await cache.entry(forKey: "a")
        #expect(entry?.data == Data("two".utf8))
        #expect(entry?.storedAt == t0.addingTimeInterval(60))
    }

    @Test(arguments: try makeCaches())
    func pruneRemovesOnlyOlderEntries(cache: any ResponseCaching) async {
        await cache.store(Data("old".utf8), forKey: "old", at: t0)
        await cache.store(Data("new".utf8), forKey: "new", at: t0.addingTimeInterval(3_600))
        await cache.removeEntries(olderThan: t0.addingTimeInterval(60))
        #expect(await cache.entry(forKey: "old") == nil)
        #expect(await cache.entry(forKey: "new") != nil)
    }

    @Test(arguments: try makeCaches())
    func removeAllClearsEverything(cache: any ResponseCaching) async {
        await cache.store(Data("a".utf8), forKey: "a", at: t0)
        await cache.store(Data("b".utf8), forKey: "b", at: t0)
        await cache.removeAll()
        #expect(await cache.entry(forKey: "a") == nil)
        #expect(await cache.entry(forKey: "b") == nil)
    }

    @Test func persistsAcrossInstancesOnDisk() async throws {
        // SwiftData creates sidecar files next to the store, so give the test its own folder.
        let folder = URL.temporaryDirectory.appending(path: "ResponseCacheTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "Cache.store")

        let first = try SwiftDataResponseCache.make(url: url)
        await first.store(Data("saved".utf8), forKey: "k", at: t0)

        let second = try SwiftDataResponseCache.make(url: url)
        #expect(await second.entry(forKey: "k")?.data == Data("saved".utf8))
    }
}
