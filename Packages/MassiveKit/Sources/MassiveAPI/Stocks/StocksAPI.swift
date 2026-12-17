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
    public static func snapshot(ticker: String) -> Endpoint<StockSnapshotResponseDTO> {
        Endpoint(path: "/v2/snapshot/locale/us/markets/stocks/tickers/\(ticker)", cachePolicy: .live)
    }

    /// `GET /v2/snapshot/locale/us/markets/stocks/tickers?tickers=…` — snapshots for several tickers
    /// in one request (requires a plan with snapshot access).
    public static func snapshots(tickers: [String]) -> Endpoint<StockSnapshotsResponseDTO> {
        Endpoint(
            path: "/v2/snapshot/locale/us/markets/stocks/tickers",
            queryItems: [URLQueryItem(name: "tickers", value: tickers.joined(separator: ","))],
            cachePolicy: .live
        )
    }

    /// `GET /v2/aggs/grouped/locale/us/market/stocks/{date}` — the daily bar of every US stock
    /// for one trading day (included in all plans). Empty on non-trading days.
    /// - Parameter date: The trading day, as a date whose UTC calendar day is that day.
    public static func groupedDaily(date: Date, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarDTO>> {
        Endpoint(
            path: "/v2/aggs/grouped/locale/us/market/stocks/\(DateUtils.dayString(from: date))",
            queryItems: [URLQueryItem(name: "adjusted", value: String(adjusted))],
            // Large (1–2 MB) and fixed once a session has closed.
            cachePolicy: .daily
        )
    }

    /// `GET /v2/aggs/ticker/{ticker}/prev` — the previous trading day's bar.
    public static func previousClose(ticker: String, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarDTO>> {
        Endpoint(
            path: "/v2/aggs/ticker/\(ticker)/prev",
            queryItems: [URLQueryItem(name: "adjusted", value: String(adjusted))],
            cachePolicy: .hourly
        )
    }

    /// `GET /v2/aggs/ticker/{ticker}/range/1/day/{from}/{to}` — daily bars, oldest first.
    public static func dailyBars(ticker: String, from: Date, to: Date, adjusted: Bool = true) -> Endpoint<MassiveListResponse<AggregateBarDTO>> {
        Endpoint(
            path: "/v2/aggs/ticker/\(ticker)/range/1/day/\(DateUtils.dayString(from: from))/\(DateUtils.dayString(from: to))",
            queryItems: [
                URLQueryItem(name: "adjusted", value: String(adjusted)),
                URLQueryItem(name: "sort", value: "asc")
            ],
            cachePolicy: .intraday
        )
    }
}
