//
//  EconomyResponses.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/4/26.
//

import Foundation

/// A daily Treasury yield curve observation. Yields are percentages; any maturity may be missing.
public struct TreasuryYieldResponse: Decodable, Sendable, Equatable {
    public let date: String
    public let yield1Month: Double?
    public let yield3Month: Double?
    public let yield6Month: Double?
    public let yield1Year: Double?
    public let yield2Year: Double?
    public let yield3Year: Double?
    public let yield5Year: Double?
    public let yield7Year: Double?
    public let yield10Year: Double?
    public let yield20Year: Double?
    public let yield30Year: Double?

    enum CodingKeys: String, CodingKey {
        case date
        case yield1Month = "yield_1_month"
        case yield3Month = "yield_3_month"
        case yield6Month = "yield_6_month"
        case yield1Year = "yield_1_year"
        case yield2Year = "yield_2_year"
        case yield3Year = "yield_3_year"
        case yield5Year = "yield_5_year"
        case yield7Year = "yield_7_year"
        case yield10Year = "yield_10_year"
        case yield20Year = "yield_20_year"
        case yield30Year = "yield_30_year"
    }
}

/// A monthly inflation observation (CPI and PCE indices).
public struct InflationResponse: Decodable, Sendable, Equatable {
    public let date: String
    public let cpi: Double?
    public let cpiCore: Double?
    public let cpiYearOverYear: Double?
    public let pce: Double?
    public let pceCore: Double?
    public let pceSpending: Double?

    enum CodingKeys: String, CodingKey {
        case date
        case cpi
        case cpiCore = "cpi_core"
        case cpiYearOverYear = "cpi_year_over_year"
        case pce
        case pceCore = "pce_core"
        case pceSpending = "pce_spending"
    }
}
