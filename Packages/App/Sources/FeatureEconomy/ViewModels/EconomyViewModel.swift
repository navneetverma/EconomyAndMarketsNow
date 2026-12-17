//
//  EconomyViewModel.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/7/26.
//

import Foundation
import Observation

/// Owns one `DatasetViewModel` per dataset so loaded data survives navigating back and forth.
@Observable
public final class EconomyViewModel {
    /// How many observations each list requests.
    nonisolated enum Limits {
        static let treasuryYields = 30
        static let inflation = 24
        static let inflationExpectations = 30
        static let laborMarket = 24
        static let fundingConditions = 30
    }

    public let treasuryYields: DatasetViewModel<YieldCurve>
    public let inflation: DatasetViewModel<InflationReading>
    public let inflationExpectations: DatasetViewModel<InflationExpectationsReading>
    public let laborMarket: DatasetViewModel<LaborMarketReading>
    public let fundingConditions: DatasetViewModel<FundingConditionsReading>

    public init(service: any EconomyServiceProtocol) {
        treasuryYields = DatasetViewModel { try await service.treasuryYields(limit: Limits.treasuryYields) }
        inflation = DatasetViewModel { try await service.inflation(limit: Limits.inflation) }
        inflationExpectations = DatasetViewModel { try await service.inflationExpectations(limit: Limits.inflationExpectations) }
        laborMarket = DatasetViewModel { try await service.laborMarket(limit: Limits.laborMarket) }
        fundingConditions = DatasetViewModel { try await service.fundingConditions(limit: Limits.fundingConditions) }
    }
}
