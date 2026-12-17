// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "MassiveKit",
    platforms: [
        .iOS("27.0"),
        .macOS("26.0"),
        .visionOS("27.0")
    ],
    products: [
        .library(name: "MassiveShared", targets: ["MassiveShared"]),
        .library(name: "MassiveAuth", targets: ["MassiveAuth"]),
        .library(name: "MassiveClient", targets: ["MassiveClient"]),
        .library(name: "MassiveAPI", targets: ["MassiveAPI"])
    ],
    dependencies: [
        .package(path: "../Bedrock")
    ],
    targets: [
        .target(name: "MassiveShared"),
        .target(
            name: "MassiveAuth",
            dependencies: [
                "MassiveShared",
                .product(name: "KeychainStorage", package: "Bedrock")
            ]
        ),
        .target(
            name: "MassiveClient",
            dependencies: [
                "MassiveShared",
                "MassiveAuth",
                .product(name: "ResponseCache", package: "Bedrock")
            ]
        ),
        .target(
            name: "MassiveAPI",
            dependencies: [
                "MassiveShared",
                .product(name: "Utils", package: "Bedrock")
            ]
        ),
        .testTarget(
            name: "MassiveClientTests",
            dependencies: [
                "MassiveClient",
                "MassiveAuth",
                "MassiveShared",
                .product(name: "ResponseCache", package: "Bedrock")
            ]
        ),
        .testTarget(
            name: "MassiveAPITests",
            dependencies: ["MassiveAPI", "MassiveShared"],
            resources: [.copy("Fixtures")]
        )
    ]
)
