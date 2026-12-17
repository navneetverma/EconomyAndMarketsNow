//
//  ForexAPI.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation
import MassiveShared

/// REST endpoints for currencies.
public enum ForexAPI {
    /// `GET /v1/conversion/{from}/{to}` — converts `amount` at the latest rate.
    public static func conversion(from: String, to: String, amount: Double, precision: Int = 4) -> Endpoint<CurrencyConversionDTO> {
        Endpoint(
            path: "/v1/conversion/\(from)/\(to)",
            queryItems: [
                URLQueryItem(name: "amount", value: String(amount)),
                URLQueryItem(name: "precision", value: String(precision))
            ],
            cachePolicy: .live
        )
    }

    /// `GET /v2/aggs/ticker/C:{from}{to}/prev` — the previous day's bar for a currency pair.
    public static func previousClose(from: String, to: String) -> Endpoint<MassiveListResponse<AggregateBarDTO>> {
        Endpoint(path: "/v2/aggs/ticker/C:\(from)\(to)/prev", cachePolicy: .hourly)
    }
}
