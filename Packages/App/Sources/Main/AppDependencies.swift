//
//  AppDependencies.swift
//  Main
//
//  Created by Navneet Verma on 12/9/26.
//

import FeatureCrypto
import FeatureCurrency
import FeatureEconomy
import FeatureStocks
import Foundation
import MassiveAuth
import MassiveClient
import os
import ResponseCache

/// The composition root: the only place concrete network types are created.
/// Features receive just the service protocols they need.
public struct AppDependencies {
    /// Saved responses older than this are deleted at launch.
    static let cacheRetention: TimeInterval = 30 * 24 * 60 * 60

    public let keyStore: any APIKeyStoring
    public let responseCache: any ResponseCaching
    public let stocksService: any StocksServiceProtocol
    public let cryptoService: any CryptoServiceProtocol
    public let economyService: any EconomyServiceProtocol
    public let currencyService: any CurrencyServiceProtocol

    public init(
        keyStore: any APIKeyStoring,
        responseCache: any ResponseCaching,
        stocksService: any StocksServiceProtocol,
        cryptoService: any CryptoServiceProtocol,
        economyService: any EconomyServiceProtocol,
        currencyService: any CurrencyServiceProtocol
    ) {
        self.keyStore = keyStore
        self.responseCache = responseCache
        self.stocksService = stocksService
        self.cryptoService = cryptoService
        self.economyService = economyService
        self.currencyService = currencyService
    }

    /// Production wiring: Keychain-backed key, live Massive client behind a SwiftData response cache.
    public static func live(
        keychainService: String = Bundle.main.bundleIdentifier ?? "EconomyAndMarketsNow"
    ) -> AppDependencies {
        let keyStore = KeychainAPIKeyProvider(service: keychainService)
        let cache = makeResponseCache()
        let client = CachingHTTPClient(loader: MassiveHTTPClient(apiKeyProvider: keyStore), cache: cache)
        return AppDependencies(
            keyStore: keyStore,
            responseCache: cache,
            stocksService: LiveStocksService(client: client),
            cryptoService: LiveCryptoService(client: client),
            economyService: LiveEconomyService(client: client),
            currencyService: LiveCurrencyService(client: client)
        )
    }

    /// Mock wiring for previews.
    public static func preview(apiKey: String? = "preview-key") -> AppDependencies {
        AppDependencies(
            keyStore: InMemoryAPIKeyStore(key: apiKey),
            responseCache: InMemoryResponseCache(),
            stocksService: MockStocksService(),
            cryptoService: MockCryptoService(),
            economyService: MockEconomyService(),
            currencyService: MockCurrencyService()
        )
    }

    /// Deletes saved responses past the retention period.
    func pruneResponseCache(now: Date = .now) async {
        await responseCache.removeEntries(olderThan: now.addingTimeInterval(-Self.cacheRetention))
    }

    /// Opens the on-disk cache. If the store can't be opened, the app still works with an
    /// in-memory cache for this session rather than failing.
    private static func makeResponseCache() -> any ResponseCaching {
        do {
            return try SwiftDataResponseCache.make()
        } catch {
            Logger(subsystem: "EconomyAndMarketsNow", category: "Cache")
                .error("Falling back to in-memory cache: \(error.localizedDescription, privacy: .public)")
            return InMemoryResponseCache()
        }
    }
}
