//
//  EconomySamples.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Foundation

/// Sample observations for previews and tests, newest first.
nonisolated public enum EconomySamples {
    /// 2025-12-17 00:00 UTC.
    private static let latestDay: TimeInterval = 1_765_929_600
    /// 2025-11-01 00:00 UTC.
    private static let latestMonth: TimeInterval = 1_761_955_200
    private static let day: TimeInterval = 86_400
    /// Average month length, good enough to step back one calendar month per sample.
    private static let month: TimeInterval = 2_629_800

    private static func dayDate(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: latestDay - Double(offset) * day)
    }

    private static func monthDate(_ offset: Int) -> Date {
        Date(timeIntervalSince1970: latestMonth - Double(offset) * month)
    }

    public static let yieldCurves: [YieldCurve] = (0..<5).map { (offset: Int) -> YieldCurve in
        let shift = Double(offset) * 0.02
        let base: [(String, Double)] = [
            ("1M", 3.92), ("3M", 3.85), ("6M", 3.74), ("1Y", 3.61), ("2Y", 3.48),
            ("5Y", 3.66), ("10Y", 4.14), ("30Y", 4.79)
        ]
        let points = base.map { YieldPoint(maturity: $0.0, rate: $0.1 - shift) }
        return YieldCurve(date: dayDate(offset), points: points)
    }

    public static let inflation: [InflationReading] = (0..<6).map { (offset: Int) -> InflationReading in
        let step = Double(offset)
        return InflationReading(
            date: monthDate(offset),
            cpiYearOverYear: 2.9 + step * 0.05,
            cpi: 324.1 - step * 0.7,
            cpiCore: 330.4 - step * 0.8,
            pce: 126.8 - step * 0.3,
            pceCore: 126.1 - step * 0.3,
            pceSpending: 20_945.6 - step * 40
        )
    }

    public static let inflationExpectations: [InflationExpectationsReading] = (0..<5).map { (offset: Int) -> InflationExpectationsReading in
        let step = Double(offset) * 0.01
        // Model estimates are monthly, so only the oldest sample carries them.
        let hasModel = offset == 4
        return InflationExpectationsReading(
            date: dayDate(offset),
            market5Year: 2.31 - step,
            market10Year: 2.27 - step,
            forward5Year5Year: 2.23 - step,
            model1Year: hasModel ? 2.71 : nil,
            model5Year: hasModel ? 2.48 : nil,
            model10Year: hasModel ? 2.52 : nil,
            model30Year: hasModel ? 2.67 : nil
        )
    }

    public static let laborMarket: [LaborMarketReading] = (0..<6).map { (offset: Int) -> LaborMarketReading in
        let step = Double(offset)
        return LaborMarketReading(
            date: monthDate(offset),
            unemploymentRate: 4.4 - step * 0.05,
            participationRate: 62.4,
            averageHourlyEarnings: 36.67 - step * 0.12,
            // Job openings are published a month later than the other series.
            jobOpenings: offset == 0 ? nil : 7_400 + step * 60
        )
    }

    public static let fundingConditions: [FundingConditionsReading] = (0..<5).map { (offset: Int) -> FundingConditionsReading in
        let step = Double(offset) * 0.01
        return FundingConditionsReading(
            date: dayDate(offset),
            fedFundsTargetLower: 3.5,
            fedFundsTargetUpper: 3.75,
            effectiveFedFundsRate: 3.64,
            effectiveFedFundsVolume: 101,
            interestOnReserveBalances: 3.65,
            sofr: .init(rate: 3.67 - step, percentile25: 3.62, percentile75: 3.72, volume: 2_874),
            obfr: .init(rate: 3.63, percentile25: 3.6, percentile75: 3.65, volume: 214),
            tgcr: .init(rate: 3.64 - step, percentile25: 3.6, percentile75: 3.68, volume: 1_189),
            overnightRepoAmount: 0,
            overnightReverseRepoAmount: 6.2 + Double(offset),
            financialCommercialPaper90Day: 3.78,
            nonfinancialCommercialPaper90Day: 3.7
        )
    }
}
