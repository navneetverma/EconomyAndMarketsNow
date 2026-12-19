//
//  CryptoAPI.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/14/26.
//

import Foundation
import MassiveShared
import Utils

/// Crypto snapshot responses have the same shape as stock snapshots.
public typealias CryptoSnapshotResponse = StockSnapshotResponse
public typealias CryptoSnapshotsResponse = StockSnapshotsResponse

/// REST endpoints for crypto pairs. Tickers use Massive's `X:` prefix, e.g. `X:BTCUSD`.
public enum CryptoAPI {
    /// `GET /v2/snapshot/locale/global/markets/crypto/tickers?tickers=…` — snapshots for several pairs
    /// in one request (requires a Currencies Starter plan or higher).
    public static func snapshots(tickers: [String]) -> Endpoint<CryptoSnapshotsResponse> {
        Endpoint(
            path: "/v2/snapshot/locale/global/markets/crypto/tickers",
            queryItems: [URLQueryItem(name: "tickers", value: tickers.joined(separator: ","))]
        )
    }

    /// `GET /v2/snapshot/locale/global/markets/crypto/tickers/{ticker}` (requires a plan with snapshot access).
    public static func snapshot(ticker: String) -> Endpoint<CryptoSnapshotResponse> {
        Endpoint(path: "/v2/snapshot/locale/global/markets/crypto/tickers/\(ticker)")
    }

    /// `GET /v2/aggs/grouped/locale/global/market/crypto/{date}` — the daily bar of every crypto pair
    /// for one UTC day (included in all Currencies plans).
    public static func groupedDaily(date: Date) -> Endpoint<MassiveListResponse<AggregateBarResponse>> {
        Endpoint(
            path: "/v2/aggs/grouped/locale/global/market/crypto/\(DateUtils.dayString(from: date))",
            queryItems: [URLQueryItem(name: "adjusted", value: "true")]
        )
    }

    /// `GET /v2/aggs/ticker/{ticker}/range/1/day/{from}/{to}` — daily bars, oldest first.
    /// Saved under a key without the dates, so yesterday's bars are still found today if the request fails.
    public static func dailyBars(ticker: String, from: Date, to: Date) -> Endpoint<MassiveListResponse<AggregateBarResponse>> {
        Endpoint(
            path: "/v2/aggs/ticker/\(ticker)/range/1/day/\(DateUtils.dayString(from: from))/\(DateUtils.dayString(from: to))",
            queryItems: [
                URLQueryItem(name: "adjusted", value: "true"),
                URLQueryItem(name: "sort", value: "asc")
            ],
            cacheKey: DailyBarsCacheKey.make(ticker: ticker, from: from, to: to, adjusted: true)
        )
    }
}
