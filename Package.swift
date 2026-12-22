// swift-tools-version:5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "Flagship",
    platforms: [
        .iOS(.v13)
    ],
    products: [
        /// ABTasty-only SDK (does not link Wingify-FME — smaller binary).
        .library(
            name: "Flagship",
            targets: ["Flagship"]
        ),
        /// Dual-engine add-on: link **in addition to** `Flagship` when you need Wingify.
        .library(
            name: "FlagshipWingify",
            targets: ["FlagshipWingify"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/wingify/vwo-fme-ios-sdk", from: "1.85.0")
    ],
    targets: [
        .target(
            name: "Flagship",
            dependencies: [],
            path: "FlagShip/Source",
            exclude: ["WingifyBridge"]
        ),
        .target(
            name: "FlagshipWingify",
            dependencies: [
                "Flagship",
                .product(name: "Wingify-FME", package: "vwo-fme-ios-sdk")
            ],
            path: "FlagShip/Source/WingifyBridge"
        )
    ]
)
