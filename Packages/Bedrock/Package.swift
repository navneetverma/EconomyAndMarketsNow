// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "Bedrock",
    platforms: [
        .iOS("27.0"),
        .macOS("26.0"),
        .visionOS("27.0")
    ],
    products: [
        .library(name: "KeychainStorage", targets: ["KeychainStorage"]),
        .library(name: "Utils", targets: ["Utils"]),
        .library(name: "ResponseCache", targets: ["ResponseCache"])
    ],
    targets: [
        .target(name: "KeychainStorage"),
        .target(name: "Utils"),
        .target(name: "ResponseCache"),
        .testTarget(name: "KeychainStorageTests", dependencies: ["KeychainStorage"]),
        .testTarget(name: "UtilsTests", dependencies: ["Utils"]),
        .testTarget(name: "ResponseCacheTests", dependencies: ["ResponseCache"])
    ]
)
