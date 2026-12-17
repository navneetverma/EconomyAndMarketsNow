//
//  EconomicDataset.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Foundation

/// The datasets offered on the Economic Data tab, in display order.
nonisolated public enum EconomicDataset: String, CaseIterable, Identifiable, Hashable, Sendable {
    case treasuryYields
    case inflation
    case inflationExpectations
    case laborMarket
    case fundingConditions

    public var id: String { rawValue }

    public var title: LocalizedStringResource {
        switch self {
        case .treasuryYields: "Treasury Yields"
        case .inflation: "Inflation"
        case .inflationExpectations: "Inflation Expectations"
        case .laborMarket: "Labor Market"
        case .fundingConditions: "Funding Conditions"
        }
    }

    public var summary: LocalizedStringResource {
        switch self {
        case .treasuryYields: "Daily U.S. Treasury yield curve"
        case .inflation: "Monthly CPI and PCE"
        case .inflationExpectations: "Market and model inflation outlooks"
        case .laborMarket: "Unemployment, participation, earnings, openings"
        case .fundingConditions: "Overnight rates, repo and commercial paper"
        }
    }

    public var systemImage: String {
        switch self {
        case .treasuryYields: "chart.line.uptrend.xyaxis"
        case .inflation: "cart"
        case .inflationExpectations: "binoculars"
        case .laborMarket: "person.3"
        case .fundingConditions: "banknote"
        }
    }

    /// Whether observations are monthly (shown as "November 2025") rather than daily.
    public var isMonthly: Bool {
        switch self {
        case .inflation, .laborMarket: true
        case .treasuryYields, .inflationExpectations, .fundingConditions: false
        }
    }
}
