//
//  DateUtilsTests.swift
//  MassiveKitTests
//
//  Created by Navneet Verma on 12/1/26.
//

import Foundation
import Testing
@testable import MassiveKit

struct DateUtilsTests {
    @Test func dayStringRoundTrip() throws {
        let date = try #require(DateUtils.date(fromDayString: "2025-06-01"))
        #expect(DateUtils.dayString(from: date) == "2025-06-01")
    }

    @Test func malformedDayStringReturnsNil() {
        #expect(DateUtils.date(fromDayString: "2025/06/01") == nil)
        #expect(DateUtils.date(fromDayString: "") == nil)
    }

    @Test func epochMilliseconds() {
        let date = DateUtils.date(fromEpochMilliseconds: 1_577_941_200_000)
        #expect(DateUtils.dayString(from: date) == "2020-01-02")
    }

    @Test func addingDays() throws {
        let date = try #require(DateUtils.date(fromDayString: "2025-03-01"))
        #expect(DateUtils.dayString(from: DateUtils.date(byAddingDays: -1, to: date)) == "2025-02-28")
    }
}
