// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "WingifyOpenFeatureProvider",
    platforms: [
        // OpenFeature Swift SDK requires iOS 14+/macOS 11+/tvOS 14+/watchOS 7+
        .iOS(.v14),
        .macOS(.v11),
        .tvOS(.v14),
        .watchOS(.v7),
    ],
    products: [
        .library(
            name: "WingifyOpenFeatureProvider",
            targets: ["WingifyOpenFeatureProvider"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/open-feature/swift-sdk.git", exact: "0.3.0"),
        .package(url: "https://github.com/wingify/vwo-fme-ios-sdk.git", from: "1.65.0"),
    ],
    targets: [
        .target(
            name: "WingifyOpenFeatureProvider",
            dependencies: [
                .product(name: "OpenFeature", package: "swift-sdk"),
                .product(name: "Wingify-FME", package: "vwo-fme-ios-sdk"),
            ],
            path: "Sources/WingifyOpenFeatureProvider"
        ),
        .testTarget(
            name: "WingifyOpenFeatureProviderTests",
            dependencies: ["WingifyOpenFeatureProvider"],
            path: "Tests/WingifyOpenFeatureProviderTests"
        ),
    ]
)
