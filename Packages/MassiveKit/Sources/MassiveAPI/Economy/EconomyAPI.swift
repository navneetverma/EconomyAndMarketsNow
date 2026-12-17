//
//  EconomyAPI.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation
import MassiveShared

/// REST endpoints for Federal Reserve economic data.
public enum EconomyAPI {
    /// `GET /fed/v1/treasury-yields` — most recent observations first.
    public static func treasuryYields(limit: Int = 30) -> Endpoint<MassiveListResponse<TreasuryYieldDTO>> {
        Endpoint(path: "/fed/v1/treasury-yields", queryItems: latestFirst(limit: limit), cachePolicy: .daily)
    }

    /// `GET /fed/v1/inflation` — most recent observations first.
    public static func inflation(limit: Int = 12) -> Endpoint<MassiveListResponse<InflationDTO>> {
        Endpoint(path: "/fed/v1/inflation", queryItems: latestFirst(limit: limit), cachePolicy: .daily)
    }

    /// `GET /fed/v1/inflation-expectations` — most recent observations first.
    public static func inflationExpectations(limit: Int = 30) -> Endpoint<MassiveListResponse<InflationExpectationsDTO>> {
        Endpoint(path: "/fed/v1/inflation-expectations", queryItems: latestFirst(limit: limit), cachePolicy: .daily)
    }

    /// `GET /fed/v1/labor-market` — most recent observations first.
    public static func laborMarket(limit: Int = 13) -> Endpoint<MassiveListResponse<LaborMarketDTO>> {
        Endpoint(path: "/fed/v1/labor-market", queryItems: latestFirst(limit: limit), cachePolicy: .daily)
    }

    /// `GET /fed/v1/funding-conditions` — most recent observations first.
    public static func fundingConditions(limit: Int = 10) -> Endpoint<MassiveListResponse<FundingConditionsDTO>> {
        Endpoint(path: "/fed/v1/funding-conditions", queryItems: latestFirst(limit: limit), cachePolicy: .daily)
    }

    private static func latestFirst(limit: Int) -> [URLQueryItem] {
        [
            URLQueryItem(name: "sort", value: "date.desc"),
            URLQueryItem(name: "limit", value: String(limit))
        ]
    }
}
