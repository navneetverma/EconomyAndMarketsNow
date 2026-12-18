// swift-tools-version: 6.2

import PackageDescription

/// UI-layer settings shared by every App target: SwiftUI code runs on the main actor by default.
let uiSettings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self)
]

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
        .package(path: "../Bedrock"),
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
                .product(name: "MassiveClient", package: "MassiveKit"),
                .product(name: "MassiveAuth", package: "MassiveKit"),
                .product(name: "ResponseCache", package: "Bedrock")
            ],
            resources: [.process("Resources")],
            swiftSettings: uiSettings,
            plugins: [.plugin(name: "SwiftLintBuildToolPlugin", package: "SwiftLintPlugins")]
        ),
        .target(
            name: "Shared",
            dependencies: [
                "DesignSystem",
                .product(name: "MassiveShared", package: "MassiveKit")
            ],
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
            dependencies: [
                "Shared",
                "DesignSystem",
                .product(name: "MassiveAuth", package: "MassiveKit"),
                .product(name: "ResponseCache", package: "Bedrock")
            ],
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
                .product(name: "MassiveAPI", package: "MassiveKit"),
                .product(name: "MassiveClient", package: "MassiveKit"),
                .product(name: "MassiveShared", package: "MassiveKit"),
                .product(name: "MassiveAuth", package: "MassiveKit"),
                .product(name: "Utils", package: "Bedrock"),
                .product(name: "ResponseCache", package: "Bedrock")
            ],
            swiftSettings: uiSettings
        )
    ]
)

/// Feature modules may only see shared UI and the network/domain layer — never each other.
var featureDependencies: [Target.Dependency] {
    [
        "Shared",
        "DesignSystem",
        .product(name: "MassiveAPI", package: "MassiveKit"),
        .product(name: "MassiveClient", package: "MassiveKit"),
        .product(name: "MassiveShared", package: "MassiveKit"),
        .product(name: "Utils", package: "Bedrock")
    ]
}
