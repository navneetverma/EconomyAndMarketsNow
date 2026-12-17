//
//  TradingCalendar.swift
//  FeatureStocks
//
//  Created by Navneet Verma on 12/11/26.
//

import Foundation

/// Works out which recent days may have end-of-day data for the US stock market.
nonisolated enum TradingCalendar {
    private static let marketTimeZone = TimeZone(identifier: "America/New_York")!
    /// End-of-day summaries are published after the 4 p.m. close; allow an hour.
    private static let summaryReadyHour = 17

    private static var marketCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = marketTimeZone
        return calendar
    }

    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// The most recent weekdays (in New York) whose daily summary may be available, newest first.
    /// Today is included only after the summary is ready. Weekends are skipped locally;
    /// holidays aren't, so callers must tolerate an empty day.
    ///
    /// Each date is midnight UTC of that New York calendar day, matching `DateUtils.dayString`.
    static func recentSessionDays(before now: Date, count: Int) -> [Date] {
        let calendar = marketCalendar
        let hour = calendar.component(.hour, from: now)
        // Anchor at noon so stepping by days never crosses a DST boundary into the wrong date.
        guard var day = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: now) else { return [] }
        if hour < summaryReadyHour, let yesterday = calendar.date(byAdding: .day, value: -1, to: day) {
            day = yesterday
        }

        var result: [Date] = []
        while result.count < count {
            if !calendar.isDateInWeekend(day) {
                let parts = calendar.dateComponents([.year, .month, .day], from: day)
                if let utcDay = utcCalendar.date(from: parts) {
                    result.append(utcDay)
                }
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return result
    }
}
