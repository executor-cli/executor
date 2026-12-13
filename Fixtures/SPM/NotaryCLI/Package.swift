// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NotaryCLI",
    platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "notary-hello")]
)
