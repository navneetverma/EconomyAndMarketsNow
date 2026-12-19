//
//  MassiveResponse.swift
//  MassiveShared
//
//  Created by Navneet Verma on 12/2/26.
//

import Foundation

/// The common envelope returned by Massive list endpoints:
/// `{ "status": "OK", "results": [...], "next_url": "..." }`.
public struct MassiveListResponse<Item: Decodable & Sendable>: Decodable, Sendable {
    public let status: String?
    public let results: [Item]
    public let nextURL: String?

    enum CodingKeys: String, CodingKey {
        case status
        case results
        case nextURL = "next_url"
    }

    public init(status: String?, results: [Item], nextURL: String?) {
        self.status = status
        self.results = results
        self.nextURL = nextURL
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        // Massive omits `results` entirely when a query matches nothing.
        results = try container.decodeIfPresent([Item].self, forKey: .results) ?? []
        nextURL = try container.decodeIfPresent(String.self, forKey: .nextURL)
    }
}
