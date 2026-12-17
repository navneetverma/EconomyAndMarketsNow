//
//  SavedDataNote.swift
//  Shared
//
//  Created by Navneet Verma on 12/13/26.
//

import DesignSystem
import SwiftUI

/// Tells the user a screen is showing saved data because the live update failed
/// (API limit reached, offline, or a server error).
public struct SavedDataNote: View {
    private let date: Date

    /// - Parameter date: When the shown data was saved.
    public init(date: Date) {
        self.date = date
    }

    public var body: some View {
        Label {
            Text("Saved data from \(Self.formatted(date)) — live update unavailable")
        } icon: {
            Image(systemName: "clock.arrow.circlepath")
        }
        .font(.footnote)
        .foregroundStyle(.detailText)
    }

    /// Time only for today ("10:32 AM"), otherwise date and time ("Dec 16, 10:32 AM").
    static func formatted(_ date: Date, calendar: Calendar = .current) -> String {
        calendar.isDateInToday(date)
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }
}

#Preview {
    List {
        SavedDataNote(date: .now.addingTimeInterval(-900))
        SavedDataNote(date: .now.addingTimeInterval(-90_000))
    }
}
