//
//  EconomyFormatting.swift
//  FeatureEconomy
//
//  Created by Navneet Verma on 12/10/26.
//

import Foundation
import Shared

/// Economic observations are calendar dates; format them in UTC so the day never shifts.
/// Always format to a `String` first: `Text(_:format:)` would replace the time zone with the environment's.
enum EconomyDateFormat {
    static let day = Date.FormatStyle(timeZone: .gmt).month(.abbreviated).day().year()
    static let month = Date.FormatStyle(timeZone: .gmt).month(.wide).year()

    static func string(for date: Date, monthly: Bool) -> String {
        date.formatted(monthly ? month : day)
    }
}

extension Double {
    /// Formats an amount given in billions of USD compactly ("$214.5B", "$20.9T").
    func billionsOfDollarsFormatted() -> String {
        (self * 1_000_000_000).formatted(.currency(code: "USD").notation(.compactName).precision(.fractionLength(0...1)))
    }

    /// Formats a USD amount ("$36.67").
    func dollarsFormatted() -> String {
        formatted(.currency(code: "USD"))
    }

    /// Formats a spread in percentage points as basis points ("+66 bp").
    func basisPointsFormatted() -> String {
        let basisPoints = (self * 100).rounded()
        return "\(basisPoints.formatted(.number.precision(.fractionLength(0)).sign(strategy: .always(includingZero: false)))) bp"
    }
}
