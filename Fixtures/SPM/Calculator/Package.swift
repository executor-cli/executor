// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Calculator",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "Calculator", targets: ["Calculator"]),
        .executable(name: "calc", targets: ["calc"])
    ],
    targets: [
        .target(name: "CalculatorCore"),
        .target(name: "Calculator", dependencies: ["CalculatorCore"]),
        .executableTarget(name: "calc", dependencies: ["Calculator"]),
        .testTarget(name: "CalculatorCoreTests", dependencies: ["CalculatorCore"]),
        .testTarget(name: "CalculatorTests", dependencies: ["Calculator"])
    ]
)
