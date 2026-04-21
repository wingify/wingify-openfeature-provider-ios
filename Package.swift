// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "VWOOpenFeatureProvider",
    platforms: [
        // OpenFeature Swift SDK requires iOS 14+/macOS 11+/tvOS 14+/watchOS 7+
        .iOS(.v14),
        .macOS(.v11),
        .tvOS(.v14),
        .watchOS(.v7),
    ],
    products: [
        .library(
            name: "VWOOpenFeatureProvider",
            targets: ["VWOOpenFeatureProvider"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/open-feature/swift-sdk.git", exact: "0.3.0"),
        .package(url: "https://github.com/wingify/vwo-fme-ios-sdk.git", from: "1.16.0"),
    ],
    targets: [
        .target(
            name: "VWOOpenFeatureProvider",
            dependencies: [
                .product(name: "OpenFeature", package: "swift-sdk"),
                .product(name: "VWO-FME", package: "vwo-fme-ios-sdk"),
            ],
            path: "Sources/VWOOpenFeatureProvider"
        ),
        .testTarget(
            name: "VWOOpenFeatureProviderTests",
            dependencies: ["VWOOpenFeatureProvider"],
            path: "Tests/VWOOpenFeatureProviderTests"
        ),
    ]
)

