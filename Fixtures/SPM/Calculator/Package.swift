// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Calculator",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "Calculator", targets: ["Calculator"])
    ],
    targets: [
        .target(name: "CalculatorCore"),
        .target(name: "Calculator", dependencies: ["CalculatorCore"]),
        .testTarget(name: "CalculatorCoreTests", dependencies: ["CalculatorCore"]),
        .testTarget(name: "CalculatorTests", dependencies: ["Calculator"])
    ]
)
