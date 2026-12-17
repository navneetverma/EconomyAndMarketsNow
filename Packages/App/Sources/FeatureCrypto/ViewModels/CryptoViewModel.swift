//
//  CryptoViewModel.swift
//  FeatureCrypto
//
//  Created by Navneet Verma on 12/15/26.
//

import Foundation
import MassiveShared
import Observation
import Shared

/// The crypto watchlist: assets, their quotes, and search filtering.
@Observable
public final class CryptoViewModel {
    public let watchlist: [CryptoAsset]
    /// Quotes keyed by Massive ticker ("X:BTCUSD").
    public private(set) var quotesState: LoadState<[String: CryptoQuote]> = .idle
    /// When the shown data was saved, if a live update failed and saved data is shown instead.
    public private(set) var savedDataDate: Date?
    /// Text in the search field.
    public var searchText = ""

    private let service: any CryptoServiceProtocol

    public init(service: any CryptoServiceProtocol, watchlist: [CryptoAsset] = CryptoWatchlist.default) {
        self.service = service
        self.watchlist = watchlist
    }

    /// Watchlist entries whose symbol or name matches the search text.
    public var filteredAssets: [CryptoAsset] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return watchlist }
        return watchlist.filter { asset in
            asset.symbol.localizedStandardContains(query)
                || (asset.name?.localizedStandardContains(query) ?? false)
        }
    }

    /// An asset to look up outside the watchlist: the search text, when it looks like
    /// a crypto symbol and doesn't exactly match one already listed.
    public var lookupAsset: CryptoAsset? {
        let symbol = searchText.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard (2...10).contains(symbol.count),
              symbol.allSatisfy({ ($0.isLetter || $0.isNumber) && $0.isASCII }),
              !watchlist.contains(where: { $0.symbol == symbol })
        else { return nil }
        return CryptoAsset(symbol: symbol, name: nil)
    }

    public func quote(for asset: CryptoAsset) -> CryptoQuote? {
        quotesState.value?[asset.ticker]
    }

    public var isLoadingQuotes: Bool {
        quotesState == .loading
    }

    /// `true` when quotes can't load because no API key is stored.
    public var needsAPIKey: Bool {
        quotesState == .failed(.missingAPIKey)
    }

    /// A user-facing message when quotes failed for any reason other than a missing key.
    public var errorMessage: String? {
        guard case .failed(let failure) = quotesState, case .message(let message) = failure else { return nil }
        return message
    }

    /// `true` when the quotes are end-of-day prices rather than live snapshots.
    public var showsEndOfDay: Bool {
        quotesState.value?.values.contains(where: \.isEndOfDay) ?? false
    }

    /// Loads only when nothing is shown yet or the previous attempt failed.
    public func loadIfNeeded() async {
        guard quotesState.needsLoad else { return }
        await load()
    }

    public func load() async {
        if quotesState.value == nil { quotesState = .loading }
        do {
            let (service, tickers) = (service, watchlist.map(\.ticker))
            let (quotes, savedAt) = try await StaleDataRecorder.recording { try await service.quotes(for: tickers) }
            quotesState = .loaded(quotes)
            savedDataDate = savedAt
        } catch is CancellationError {
            return
        } catch {
            quotesState = .failed(LoadFailure(error))
        }
    }
}
