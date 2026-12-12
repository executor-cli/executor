// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.
// The documentation
// https://github.com/swiftlang/swift-package-manager/blob/main/Documentation/Usage.md#creating-an-executable-package

import PackageDescription

let package = Package(
    name: "executor",
    platforms: [.macOS(.v14), .iOS(.v13)],
    products: [
        .library(name: "CodeCoverage", targets: ["CodeCoverage"]),
        .library(name: "DeployKit", targets: ["DeployKit"]),
        .library(name: "DestinationDevices", targets: ["DestinationDevices"]),
        .library(name: "ExecutorCore", targets: ["ExecutorCore"]),
        .library(name: "SecurityKit", targets: ["SecurityKit"]),
        .library(name: "SwiftPackage", targets: ["SwiftPackage"]),
        .library(name: "TestReport", targets: ["TestReport"]),
        .library(name: "XcodeBuild", targets: ["XcodeBuild"]),
        .library(name: "ArchiveKit", targets: ["ArchiveKit"]),
        .library(name: "SemanticVersionKit", targets: ["SemanticVersionKit"]),
        .library(name: "SwiftPackageDescription", targets: ["SwiftPackageDescription"]),
        .executable(name: "executor", targets: ["executor"])
    ],
    dependencies: [
        .package(
            url: "https://github.com/apple/swift-argument-parser.git",
            from: "1.6.0"
        ),
        .package(
            url: "https://github.com/davidahouse/XCResultKit",
            from: "1.2.2"
        ),
        .package(
            url: "https://github.com/JohnSundell/Files",
            from: "4.2.0"
        ),
        .package(
            url: "https://github.com/BinaryBirds/Testify",
            exact: "1.2.0"
        ),
        .package(
            url: "https://github.com/cpisciotta/xcbeautify",
            exact: "3.1.0"
        ),
        .package(
            url: "https://github.com/tuist/Path",
            exact: "0.3.8"
        ),
        .package(
            url: "https://github.com/amine2233/swift-remote-files-storage.git",
            from: "1.0.1"
        ),
        .package(
            url: "https://github.com/amine2233/swift-command-line-kit.git",
            exact: "1.1.0"
        ),
        .package(
            url: "https://github.com/apple/swift-nio-ssl",
            from: "2.36.0"
        ),
        .package(
            url: "https://github.com/stencilproject/Stencil.git",
            from: "0.15.1"
        ),
        .package(
            url: "https://github.com/ordo-one/TextTable",
            from: "0.0.2"
        ),
        .package(
            url: "https://github.com/amine2233/swift-logger-kit.git",
            from: "1.0.0"
        ),
        .package(
            url: "https://github.com/amine2233/swift-dependencies-graph.git",
            branch: "fix/fetch-products"
        ),
        .package(
            url: "https://github.com/amine2233/apple-developer-api.git",
            from: "1.0.2"
        ),
        .package(
            url: "https://github.com/apple/swift-http-types",
            from: "1.5.0"
        )
        // .package(
        //     url: "https://github.com/SwiftPackageIndex/SemanticVersion",
        //     from: "0.5.0"
        // )
        // .package(url: "https://github.com/pointfreeco/swift-custom-dump", from: "0.11.2"),
    ],
    targets: [
        .target(
            name: "CommandLineKitExtensions",
            dependencies: [
                .product(name: "CommandLineKit", package: "swift-command-line-kit")
            ]
        ),
        .testTarget(
            name: "CommandLineKitExtensionsTests",
            dependencies: [
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions")
            ]
        ),
        .executableTarget(
            name: "executor",
            dependencies: [
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions"),
                .target(name: "ExecutorCore"),
                .product(name: "Files", package: "Files"),
                .target(name: "TestReport"),
                .target(name: "SwiftPackage"),
                .target(name: "XcodeBuild"),
                .target(name: "DestinationDevices"),
                .target(name: "CodeCoverage"),
                .product(name: "Path", package: "Path"),
                .product(name: "TextTable", package: "TextTable"),
                .target(name: "SecurityKit"),
                .target(name: "DeployKit"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .product(name: "LoggerKit", package: "swift-logger-kit"),
                .product(name: "LoggerKitStderr", package: "swift-logger-kit"),
                .product(name: "DependenciesGraphCore", package: "swift-dependencies-graph")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "TestReport",
            dependencies: [
                .product(
                    name: "XCResultKit",
                    package: "XCResultKit"
                ),
                .product(
                    name: "TestifySDK",
                    package: "testify"
                )
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "IntegrationTests",
            dependencies: [
                .target(name: "executor")
            ],
            exclude: ["README.md"]
        ),
        .testTarget(
            name: "TestReportTests",
            dependencies: [
                .target(name: "TestReport")
            ],
            resources: [
                .copy("Resources/Test-AppUnderTests.xcresult"),
                .copy("Resources/Test-AppUnderTests-failed-test.xcresult")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "SwiftPackage",
            dependencies: [
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "ArchiveKit"),
                .target(name: "ExecutorCore"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions")
            ]
        ),
        .testTarget(
            name: "SwiftPackageTests",
            dependencies: [
                .target(name: "SwiftPackage"),
                .target(name: "ArchiveKit"),
                .target(name: "ExecutorCore")
            ]
        ),
        .target(
            name: "DestinationDevices",
            dependencies: [
                .target(name: "ExecutorCore"),
                .target(name: "SemanticVersionKit"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions"),
                .product(name: "TextTable", package: "TextTable")
            ]
        ),
        .testTarget(
            name: "DestinationDevicesTests",
            dependencies: [
                .target(name: "ExecutorCore"),
                .target(name: "SemanticVersionKit"),
                .target(name: "DestinationDevices")
            ],
            resources: [
                .process("Resources")
            ]
        ),
        .target(
            name: "XcodeBuild",
            dependencies: [
                .target(name: "ArchiveKit"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions"),
                .target(name: "DestinationDevices"),
                .target(name: "ExecutorCore"),
                .product(name: "XcbeautifyLib", package: "xcbeautify"),
                .product(name: "Files", package: "Files"),
                .product(name: "Stencil", package: "Stencil"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "SwiftPackageDescription")
            ],
            resources: [
                .copy("Resources/single-doc.html"),
                .copy("Resources/multi-docs.html")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "XcodeBuildTests",
            dependencies: [
                .target(name: "XcodeBuild"),
                .target(name: "ExecutorCore"),
                .target(name: "SwiftPackageDescription")
            ],
            resources: [
                .copy("Resources/Fixtures/iOS-application-2.zip"),
                .copy("Resources/XcodebuildLogs")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "ExecutorCore",
            dependencies: [
                .product(name: "Path", package: "Path")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "ExecutorCoreTests",
            dependencies: [
                .target(name: "ExecutorCore")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "CodeCoverage",
            dependencies: [
                .target(name: "ExecutorCore"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .testTarget(
            name: "CodeCoverageTests",
            dependencies: [
                .target(name: "CodeCoverage")
            ],
            resources: [
                .copy("Resources/executor.json"),
                .copy("Resources/swift-coverage-report.json"),
                .copy("Resources/xcode_summary.xcresult"),
                .copy("Resources/Linux/SwiftCoverageReport.json"),
                .copy("Resources/Linux/XcodeBuildCoverage.json")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v5)
            ]
        ),
        .target(
            name: "SecurityKit",
            dependencies: [
                .product(name: "RemoteFilesStorage", package: "swift-remote-files-storage"),
                .product(name: "RemoteFilesStorageAWSS3", package: "swift-remote-files-storage"),
                .product(
                    name: "AppleDeveloperAPI",
                    package: "apple-developer-api",
                    condition: .when(platforms: [.macOS])
                ),
                .target(name: "ExecutorCore"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions"),
                .product(name: "NIOSSL", package: "swift-nio-ssl"),
                .product(name: "Path", package: "Path"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit")
            ]
        ),
        .testTarget(
            name: "SecurityKitTests",
            dependencies: [
                .target(name: "SecurityKit"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .product(
                    name: "AppleDeveloperAPI",
                    package: "apple-developer-api",
                    condition: .when(platforms: [.macOS])
                )
            ]
        ),
        .target(
            name: "DeployKit",
            dependencies: [
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "ExecutorCore"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions"),
                .target(name: "DestinationDevices"),
                .target(name: "XcodeBuild"),
                .target(name: "SwiftPackage"),
                .target(name: "SecurityKit"),
                .product(name: "Path", package: "Path"),
                .target(name: "ArchiveKit")
            ]
        ),
        .testTarget(
            name: "DeployKitTests",
            dependencies: [
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .product(name: "CommandLineKitTesting", package: "swift-command-line-kit"),
                .product(name: "LoggerKit", package: "swift-logger-kit"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "DeployKit")
            ]
        ),
        .target(
            name: "SemanticVersionKit",
            dependencies: [
                .target(name: "ExecutorCore")
            ]
        ),
        .testTarget(
            name: "SemanticVersionKitTests",
            dependencies: [
                .target(name: "SemanticVersionKit")
            ]
        ),
        .target(
            name: "ArchiveKit",
            dependencies: [
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "ExecutorCore"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions")
            ]
        ),
        .testTarget(
            name: "ArchiveKitTests",
            dependencies: [
                .product(name: "LoggerKit", package: "swift-logger-kit"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .target(name: "ArchiveKit")
            ]
        ),
        .target(
            name: "SwiftPackageDescription",
            dependencies: [
                .target(name: "ExecutorCore"),
                .product(name: "LoggingKitWrapper", package: "swift-logger-kit"),
                .product(name: "CommandLineKit", package: "swift-command-line-kit"),
                .target(name: "CommandLineKitExtensions")
            ]
        ),
        .testTarget(
            name: "SwiftPackageDescriptionTests",
            dependencies: [
                .target(name: "SwiftPackageDescription")
            ],
            resources: [
                .copy("Resources/package_network_middle.json"),
                .copy("Resources/package-dependency-injection-plugins.json"),
                .copy("Resources/packages.json")
            ]
        )
    ]
)
