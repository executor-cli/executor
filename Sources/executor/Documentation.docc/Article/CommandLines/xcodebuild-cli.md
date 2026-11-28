#  XcodeBuild command line

## Overview

The `xcodebuild` command provides a comprehensive interface for building, testing, archiving, and generating documentation for Xcode projects. It wraps the native `xcodebuild` tool with additional functionality and simplified commands.

## Description

```bash
OVERVIEW: Xcode command line to build, test and generate documentation.

USAGE: executor xcodebuild <subcommand>

OPTIONS:
  -h, --help              Show help information.

SUBCOMMANDS:
  test                    Test swift code using custom cli.
  destination             Test swift code using custom cli.
  docc                    Generate documentation using custom cli.
  docc-multiplatform      Generate multi-platform documentation using custom
                          cli for iOS and macOS in same time
  archive                 Archive iOS, macOS, iPad and watchOS application
                          using cli.
  exportArchive           Export archive app into iPA or App using custom cli.
  export-xctrunner        Export xctrunner aar using custom cli.

  See 'executor help xcodebuild <subcommand>' for detailed help.
```

The xcodebuild command streamlines common Xcode operations through simple CLI commands, making it easier to integrate Xcode builds into CI/CD pipelines and automation scripts.

## Examples

### Run Tests

```bash
# Run tests on iOS simulator
executor xcodebuild test --project MyApp.xcodeproj --scheme MyApp --destination "platform=iOS Simulator,name=iPhone 15"

# Run tests on macOS
executor xcodebuild test --project MyApp.xcodeproj --scheme MyApp --destination "platform=macOS"
```

### Generate Documentation

```bash
# Generate DocC documentation for a single platform
executor xcodebuild docc --project MyApp.xcodeproj --scheme MyApp

# Generate multi-platform documentation (iOS and macOS)
executor xcodebuild docc-multiplatform --project MyApp.xcodeproj --scheme MyApp
```

### Create Archive

```bash
# Archive iOS application
executor xcodebuild archive --project MyApp.xcodeproj --scheme MyApp --destination "generic/platform=iOS"

# Archive macOS application
executor xcodebuild archive --project MyApp.xcodeproj --scheme MyApp --destination "generic/platform=macOS"
```

### Export Archive

```bash
# Export archive to IPA
executor xcodebuild exportArchive --archive-path ./MyApp.xcarchive --export-path ./build

# Export with custom export options
executor xcodebuild exportArchive --archive-path ./MyApp.xcarchive --export-path ./build --export-options-plist ./ExportOptions.plist
```

### Query Destinations

```bash
# List available destinations for a scheme
executor xcodebuild destination --project MyApp.xcodeproj --scheme MyApp
```

## Sub-Commands

- <doc:xcodebuild-archive-cli>
- <doc:xcodebuild-destination-cli>
- <doc:xcodebuild-docc-cli>
- <doc:xcodebuild-docc-multiplatform-cli>
- <doc:xcodebuild-export-archive-cli>
- <doc:xcodebuild-test-cli>
- <doc:xcodebuild-export-xctrunner-cli>

## Links

- [xcodebuild | Fig](https://fig.io/manual/xcodebuild)
