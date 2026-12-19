//
//  ResponseCacheTests.swift
//  MassiveKitTests
//
//  Created by Navneet Verma on 12/12/26.
//

import Foundation
import Testing
@testable import MassiveKit

/// A unique, empty folder for one test's file cache.
private func temporaryFolder() -> URL {
    URL.temporaryDirectory.appending(path: "ResponseCacheTests-\(UUID().uuidString)", directoryHint: .isDirectory)
}

/// Runs the same behavior checks against every `ResponseCaching` implementation.
struct ResponseCacheTests {
    static func makeCaches() -> [any ResponseCaching] {
        [FileResponseCache(folder: temporaryFolder()), InMemoryResponseCache()]
    }

    private let t0 = Date(timeIntervalSince1970: 1_765_929_600)

    @Test(arguments: makeCaches())
    func storeAndRead(cache: any ResponseCaching) async {
        #expect(await cache.entry(forKey: "a") == nil)
        await cache.store(Data("one".utf8), forKey: "a", at: t0)
        #expect(await cache.entry(forKey: "a") == CacheEntry(data: Data("one".utf8), storedAt: t0))
    }

    @Test(arguments: makeCaches())
    func storeReplacesExistingEntry(cache: any ResponseCaching) async {
        await cache.store(Data("one".utf8), forKey: "a", at: t0)
        await cache.store(Data("two".utf8), forKey: "a", at: t0.addingTimeInterval(60))
        let entry = await cache.entry(forKey: "a")
        #expect(entry?.data == Data("two".utf8))
        #expect(entry?.storedAt == t0.addingTimeInterval(60))
    }

    @Test(arguments: makeCaches())
    func pruneRemovesOnlyOlderEntries(cache: any ResponseCaching) async {
        await cache.store(Data("old".utf8), forKey: "old", at: t0)
        await cache.store(Data("new".utf8), forKey: "new", at: t0.addingTimeInterval(3_600))
        await cache.removeEntries(olderThan: t0.addingTimeInterval(60))
        #expect(await cache.entry(forKey: "old") == nil)
        #expect(await cache.entry(forKey: "new") != nil)
    }

    @Test(arguments: makeCaches())
    func removeAllClearsEverything(cache: any ResponseCaching) async {
        await cache.store(Data("a".utf8), forKey: "a", at: t0)
        await cache.store(Data("b".utf8), forKey: "b", at: t0)
        await cache.removeAll()
        #expect(await cache.entry(forKey: "a") == nil)
        #expect(await cache.entry(forKey: "b") == nil)
    }

    @Test func keysWithSlashesAndQueriesAreKeptApart() async {
        let cache = FileResponseCache(folder: temporaryFolder())
        await cache.store(Data("1".utf8), forKey: "GET /v2/aggs?a=1", at: t0)
        await cache.store(Data("2".utf8), forKey: "GET /v2/aggs?a=2", at: t0)
        #expect(await cache.entry(forKey: "GET /v2/aggs?a=1")?.data == Data("1".utf8))
        #expect(await cache.entry(forKey: "GET /v2/aggs?a=2")?.data == Data("2".utf8))
    }

    @Test func persistsAcrossInstancesOnDisk() async throws {
        let folder = temporaryFolder()
        defer { try? FileManager.default.removeItem(at: folder) }

        await FileResponseCache(folder: folder).store(Data("saved".utf8), forKey: "k", at: t0)
        #expect(await FileResponseCache(folder: folder).entry(forKey: "k")?.data == Data("saved".utf8))
    }
}
