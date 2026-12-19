// swift-tools-version: 6.2

import PackageDescription

/// UI-layer settings shared by every App target: SwiftUI code runs on the main actor by default.
let uiSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self)
]

/// The networking layer: client, offline cache, API key storage, endpoints and response models.
let massiveKit: Target.Dependency = .product(name: "MassiveKit", package: "MassiveKit")

let package = Package(
    name: "App",
    platforms: [
        .iOS("27.0"),
        .macOS("26.0"),
        .visionOS("27.0")
    ],
    products: [
        // The Xcode app target links only `Main`; everything else comes in transitively.
        .library(name: "Main", targets: ["Main"])
    ],
    dependencies: [
        .package(path: "../MassiveKit"),
        .package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "0.65.1")
    ],
    targets: [
        .target(
            name: "Main",
            dependencies: [
                "Shared",
                "DesignSystem",
                "FeatureStocks",
                "FeatureCrypto",
                "FeatureEconomy",
                "FeatureCurrency",
                "FeatureSettings",
                massiveKit
            ],
            resources: [.process("Resources")],
            swiftSettings: uiSettings,
            plugins: [.plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")]
        ),
        .target(
            name: "Shared",
            dependencies: ["DesignSystem", massiveKit],
            swiftSettings: uiSettings
        ),
        .target(name: "DesignSystem", swiftSettings: uiSettings),
        .target(
            name: "MarketUI",
            dependencies: ["Shared", "DesignSystem"],
            swiftSettings: uiSettings
        ),
        .target(
            name: "FeatureStocks",
            dependencies: featureDependencies + ["MarketUI"],
            swiftSettings: uiSettings
        ),
        .target(
            name: "FeatureCrypto",
            dependencies: featureDependencies + ["MarketUI"],
            swiftSettings: uiSettings
        ),
        .target(
            name: "FeatureEconomy",
            dependencies: featureDependencies,
            swiftSettings: uiSettings
        ),
        .target(
            name: "FeatureCurrency",
            dependencies: featureDependencies,
            swiftSettings: uiSettings
        ),
        .target(
            name: "FeatureSettings",
            dependencies: featureDependencies,
            swiftSettings: uiSettings
        ),
        .testTarget(
            name: "FeatureTests",
            dependencies: [
                "FeatureStocks",
                "FeatureCrypto",
                "MarketUI",
                "FeatureEconomy",
                "FeatureCurrency",
                "FeatureSettings",
                "Shared",
                massiveKit
            ],
            swiftSettings: uiSettings
        )
    ]
)

/// Feature modules may only see shared UI and the network layer — never each other.
var featureDependencies: [Target.Dependency] {
    ["Shared", "DesignSystem", massiveKit]
}
