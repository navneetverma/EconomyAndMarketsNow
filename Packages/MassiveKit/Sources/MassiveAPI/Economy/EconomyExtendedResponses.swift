//
//  EconomyExtendedResponses.swift
//  MassiveAPI
//
//  Created by Navneet Verma on 12/10/26.
//

import Foundation

/// A daily inflation expectations observation. Values are annualized percentages.
/// Market-implied fields update on business days; Cleveland Fed model fields monthly.
public struct InflationExpectationsResponse: Decodable, Sendable, Equatable {
    public let date: String
    /// 5-year breakeven: 5-year nominal Treasury yield minus 5-year TIPS yield.
    public let market5Year: Double?
    /// 10-year breakeven: 10-year nominal Treasury yield minus 10-year TIPS yield.
    public let market10Year: Double?
    /// 5-year, 5-year forward expected inflation.
    public let forwardYears5To10: Double?
    public let model1Year: Double?
    public let model5Year: Double?
    public let model10Year: Double?
    public let model30Year: Double?

    enum CodingKeys: String, CodingKey {
        case date
        case market5Year = "market_5_year"
        case market10Year = "market_10_year"
        case forwardYears5To10 = "forward_years_5_to_10"
        case model1Year = "model_1_year"
        case model5Year = "model_5_year"
        case model10Year = "model_10_year"
        case model30Year = "model_30_year"
    }
}

/// A monthly labor market observation.
public struct LaborMarketResponse: Decodable, Sendable, Equatable {
    public let date: String
    /// Civilian unemployment rate, in percent.
    public let unemploymentRate: Double?
    /// Labor force participation rate, in percent.
    public let laborForceParticipationRate: Double?
    /// Average hourly earnings of private nonfarm employees, in USD.
    public let avgHourlyEarnings: Double?
    /// Total nonfarm job openings, in thousands.
    public let jobOpenings: Double?

    enum CodingKeys: String, CodingKey {
        case date
        case unemploymentRate = "unemployment_rate"
        case laborForceParticipationRate = "labor_force_participation_rate"
        case avgHourlyEarnings = "avg_hourly_earnings"
        case jobOpenings = "job_openings"
    }
}

/// A daily overnight funding snapshot. Rates are percentages;
/// volumes and repo/reverse repo amounts are in billions of USD.
public struct FundingConditionsResponse: Decodable, Sendable, Equatable {
    public let date: String
    public let effectiveFedFundsRate: Double?
    public let effectiveFedFundsVolume: Double?
    public let fedFundsTargetLower: Double?
    public let fedFundsTargetUpper: Double?
    public let interestOnReserveBalances: Double?
    public let securedOvernightFinancingRate: Double?
    public let sofr25thPercentile: Double?
    public let sofr75thPercentile: Double?
    public let sofrVolume: Double?
    public let overnightBankFundingRate: Double?
    public let obfr25thPercentile: Double?
    public let obfr75thPercentile: Double?
    public let obfrVolume: Double?
    public let triPartyGeneralCollateralRate: Double?
    public let tgcr25thPercentile: Double?
    public let tgcr75thPercentile: Double?
    public let triPartyGeneralCollateralVolume: Double?
    public let fedOvernightRepoTreasuryAmount: Double?
    public let fedOvernightReverseRepoTreasuryAmount: Double?
    public let financialCommercialPaper90dRate: Double?
    public let nonfinancialCommercialPaper90dRate: Double?

    enum CodingKeys: String, CodingKey {
        case date
        case effectiveFedFundsRate = "effective_fed_funds_rate"
        case effectiveFedFundsVolume = "effective_fed_funds_volume"
        case fedFundsTargetLower = "fed_funds_target_lower"
        case fedFundsTargetUpper = "fed_funds_target_upper"
        case interestOnReserveBalances = "interest_on_reserve_balances"
        case securedOvernightFinancingRate = "secured_overnight_financing_rate"
        case sofr25thPercentile = "sofr_25th_percentile"
        case sofr75thPercentile = "sofr_75th_percentile"
        case sofrVolume = "sofr_volume"
        case overnightBankFundingRate = "overnight_bank_funding_rate"
        case obfr25thPercentile = "obfr_25th_percentile"
        case obfr75thPercentile = "obfr_75th_percentile"
        case obfrVolume = "obfr_volume"
        case triPartyGeneralCollateralRate = "tri_party_general_collateral_rate"
        case tgcr25thPercentile = "tgcr_25th_percentile"
        case tgcr75thPercentile = "tgcr_75th_percentile"
        case triPartyGeneralCollateralVolume = "tri_party_general_collateral_volume"
        case fedOvernightRepoTreasuryAmount = "fed_overnight_repo_treasury_amount"
        case fedOvernightReverseRepoTreasuryAmount = "fed_overnight_reverse_repo_treasury_amount"
        case financialCommercialPaper90dRate = "financial_commercial_paper_90d_rate"
        case nonfinancialCommercialPaper90dRate = "nonfinancial_commercial_paper_90d_rate"
    }
}
