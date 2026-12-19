// swift-tools-version: 6.2

import PackageDescription

/// Everything the app needs to talk to the Massive REST API: the HTTP client, the offline
/// response cache, API key storage, endpoint definitions, response models and date helpers.
let package = Package(
    name: "MassiveKit",
    platforms: [
        .iOS("27.0"),
        .macOS("26.0"),
        .visionOS("27.0")
    ],
    products: [
        .library(name: "MassiveKit", targets: ["MassiveKit"])
    ],
    targets: [
        .target(name: "MassiveKit"),
        .testTarget(
            name: "MassiveKitTests",
            dependencies: ["MassiveKit"],
            resources: [.copy("Fixtures")]
        )
    ]
)
