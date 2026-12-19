//
//  FileResponseCache.swift
//  MassiveKit
//
//  Created by Navneet Verma on 12/18/26.
//

import CryptoKit
import Foundation
import os

/// A persistent `ResponseCaching` that keeps one file per response in a folder.
///
/// Each body is written to `<folder>/<SHA-256 of key>.json`; the file's modification date is
/// when it was saved. The default folder lives in Caches, which the system may purge under
/// storage pressure — fine for data that's only needed for offline viewing.
public actor FileResponseCache: ResponseCaching {
    private static let logger = Logger(subsystem: "MassiveKit", category: "FileResponseCache")

    private let folder: URL
    private let fileManager = FileManager.default

    public init(folder: URL = URL.cachesDirectory.appending(path: "ResponseCache", directoryHint: .isDirectory)) {
        self.folder = folder
    }

    public func entry(forKey key: String) -> CacheEntry? {
        let url = fileURL(forKey: key)
        guard let data = try? Data(contentsOf: url),
              let storedAt = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        else { return nil }
        return CacheEntry(data: data, storedAt: storedAt)
    }

    public func store(_ data: Data, forKey key: String, at date: Date) {
        let url = fileURL(forKey: key)
        do {
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            try fileManager.setAttributes([.modificationDate: date], ofItemAtPath: url.path(percentEncoded: false))
        } catch {
            Self.logger.error("Write failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func removeEntries(olderThan date: Date) {
        for url in savedFiles() {
            let storedAt = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
            if let storedAt, storedAt < date {
                try? fileManager.removeItem(at: url)
            }
        }
    }

    public func removeAll() {
        for url in savedFiles() {
            try? fileManager.removeItem(at: url)
        }
    }

    /// Keys can contain slashes and query strings, so they're hashed into safe file names.
    private func fileURL(forKey key: String) -> URL {
        let digest = SHA256.hash(data: Data(key.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return folder.appending(path: "\(name).json")
    }

    private func savedFiles() -> [URL] {
        (try? fileManager.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.contentModificationDateKey]
        )) ?? []
    }
}
