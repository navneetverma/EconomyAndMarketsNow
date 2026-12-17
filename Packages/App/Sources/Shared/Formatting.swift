//
//  Formatting.swift
//  Shared
//
//  Created by Navneet Verma on 12/5/26.
//

import Foundation

extension Double {
    /// Formats a value that is already in percent units (4.44 → "4.44%").
    public func percentFormatted(fractionDigits: Int = 2) -> String {
        (self / 100).formatted(.percent.precision(.fractionLength(fractionDigits)))
    }

    /// Formats a price with a fixed number of decimals and grouping (1234.5 → "1,234.50").
    public func priceFormatted(fractionDigits: Int = 2) -> String {
        formatted(.number.precision(.fractionLength(fractionDigits)))
    }

    /// Formats a large count compactly (28_727_868 → "28.7M").
    public func compactFormatted() -> String {
        formatted(.number.notation(.compactName).precision(.fractionLength(0...1)))
    }
}
