//
//  EconomyAndMarketsNowApp.swift
//  EconomyAndMarketsNow
//
//  Created by Navneet Verma on 12/17/26.
//

import Main
import SwiftUI

@main
struct EconomyAndMarketsNowApp: App {
    private let dependencies = AppDependencies.live()

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
        }
    }
}
