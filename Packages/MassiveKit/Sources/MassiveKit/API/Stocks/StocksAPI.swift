//
//  StocksAPI.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation
import MassiveShared
import Utils

/// REST endpoints for US stocks.
public enum StocksAPI {
    /// `GET /v2/snapshot/locale/us/markets/stocks/tickers/{ticker}` (requires a plan with snapshot access).
    public static func snapshot(ticker: String) -> Endpoint<StockSnapshotResponse> {
        Endpoint(path: "/v2/snapshot/locale/us/markets/stocks/tickers/\(ticker)")
    }

    /// `GET /v2/snapshot/locale/us/markets/stocks/tickers?tickers=…` — snapshots for several tickers
    /// in one request (requires a plan with snapshot access).
    public static func snapshots(tickers: [String]) -> Endpoint<StockSnapshotsResponse> {
        Endpoint(
            path: "/v2/snapshot/locale/us/markets/stocks/tickers",
            queryItems: [URLQueryItem(name: "tickers", value: tickers.joined(separator: ","))]
        )
    }

    /// `GET /v2/aggs/grouped/locale/us/market/stocks/{date}` — the daily bar of every US stock
    /// for one trading day (included in all plans). Empty on non-trading days.
    /// - Parameter date: The trading day, as a date whose UTC calendar day is that day.
    public static func groupedDaily(date: Date, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarResponse>> {
        Endpoint(
            path: "/v2/aggs/grouped/locale/us/market/stocks/\(DateUtils.dayString(from: date))",
            queryItems: [URLQueryItem(name: "adjusted", value: String(adjusted))]
        )
    }

    /// `GET /v2/aggs/ticker/{ticker}/prev` — the previous trading day's bar.
    public static func previousClose(ticker: String, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarResponse>> {
        Endpoint(
            path: "/v2/aggs/ticker/\(ticker)/prev",
            queryItems: [URLQueryItem(name: "adjusted", value: String(adjusted))]
        )
    }

    /// `GET /v2/aggs/ticker/{ticker}/range/1/day/{from}/{to}` — daily bars, oldest first.
    /// Saved under a key without the dates, so yesterday's bars are still found today if the request fails.
    public static func dailyBars(ticker: String, from: Date, to: Date, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarResponse>> {
        Endpoint(
            path: "/v2/aggs/ticker/\(ticker)/range/1/day/\(DateUtils.dayString(from: from))/\(DateUtils.dayString(from: to))",
            queryItems: [
                URLQueryItem(name: "adjusted", value: String(adjusted)),
                URLQueryItem(name: "sort", value: "asc")
            ],
            cacheKey: DailyBarsCacheKey.make(ticker: ticker, from: from, to: to, adjusted: adjusted)
        )
    }
}
