//
//  DateUtils.swift
//  MassiveKit
//
//  Created by Navneet Verma on 12/1/26.
//

import Foundation

/// Helpers for the date representations used by REST APIs:
/// calendar days as `yyyy-MM-dd` strings and instants as Unix epoch milliseconds.
public enum DateUtils {
    /// Calendar used for day strings. Market data days are expressed in UTC.
    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    /// Formats a date as `yyyy-MM-dd` in UTC.
    public static func dayString(from date: Date) -> String {
        let components = utcCalendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0)
    }

    /// Parses a `yyyy-MM-dd` string as midnight UTC. Returns `nil` for malformed input.
    public static func date(fromDayString string: String) -> Date? {
        let parts = string.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return utcCalendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }

    /// Converts Unix epoch milliseconds to a `Date`.
    public static func date(fromEpochMilliseconds ms: Int64) -> Date {
        Date(timeIntervalSince1970: TimeInterval(ms) / 1000)
    }

    /// Returns the date `days` days before `date`.
    public static func date(byAddingDays days: Int, to date: Date) -> Date {
        utcCalendar.date(byAdding: .day, value: days, to: date) ?? date
    }
}
