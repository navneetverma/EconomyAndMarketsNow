//
//  CachePolicy.swift
//  MassiveShared
//
//  Created by Navneet Verma on 12/13/26.
//

import Foundation

/// How an endpoint's responses are cached.
public struct CachePolicy: Sendable, Equatable {
    /// How long a saved response is served without contacting the server. Zero always goes to the network.
    public let maxAge: TimeInterval
    /// How old a saved response may be and still be shown when the live request fails
    /// (rate limited, offline, server error). Zero disables the fallback.
    public let staleIfErrorFor: TimeInterval

    public init(maxAge: TimeInterval, staleIfErrorFor: TimeInterval = CachePolicy.defaultStaleWindow) {
        self.maxAge = maxAge
        self.staleIfErrorFor = staleIfErrorFor
    }

    public static let defaultStaleWindow: TimeInterval = 7 * 24 * 60 * 60

    /// Whether responses are saved at all.
    public var isEnabled: Bool { maxAge > 0 || staleIfErrorFor > 0 }

    /// Never cached.
    public static let none = CachePolicy(maxAge: 0, staleIfErrorFor: 0)
    /// Live prices: reuse for a minute.
    public static let live = CachePolicy(maxAge: 60)
    /// Intraday-changing data such as recent daily bars.
    public static let intraday = CachePolicy(maxAge: 30 * 60)
    /// End-of-day values that rarely change within an hour.
    public static let hourly = CachePolicy(maxAge: 60 * 60)
    /// Daily or monthly series.
    public static let daily = CachePolicy(maxAge: 6 * 60 * 60)
}
