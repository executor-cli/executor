#  XcodeBuild Test command line

## Overview

The command line to test project using `xcodebuild test` it's a fallback for `xcodebuild test xcode`

## Description

```bash
OVERVIEW: Test swift code using custom cli.

USAGE: executor xcodebuild test xcode [<path>] [--scheme <scheme>] [--configuration <configuration>] [--platform <platform> ...] [--derived-data <derived-data>] [--enable-code-coverage] [--enable-clining] [--enable-automatic-package-resolution] [--no-enable-automatic-package-resolution] [<arguments> ...] [--verbose]

ARGUMENTS:
  <path>                  The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.
  <arguments>

OPTIONS:
  --scheme <scheme>       The scheme
  --configuration <configuration>
                          The configuration (default: Debug)
  --platform <platform>   The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device type if needed. (default: iOS)
  --derived-data <derived-data>
                          The derivedData
  --enable-code-coverage  The enableCodeCoverage
  --enable-clining        The enableClining
  --enable-automatic-package-resolution/--no-enable-automatic-package-resolution
                          Enable automatic package resolution, this flag fix an issue with Tuist, when the project contain a local SPM dependency contain remote dependencies. (default:
                          --enable-automatic-package-resolution)
  --verbose               See some additional information
  -h, --help              Show help information.
```

### spm

```bash
➜  $(swift build --show-bin-path)/executor xcodebuild test spm --help
OVERVIEW: Test swift code using custom cli.

USAGE: executor xcodebuild test spm [<options>] [<path>] [<arguments> ...]

ARGUMENTS:
  <path>                  The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.
  <arguments>

PLATFORM SPECIFICATION OPTIONS:
  --platform <platform>   The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device type if needed. (default: iOS)
  --device-name <device-name>
                          The device name
  --runtime-name <runtime-name>
                          The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3"

OPTIONS:
  --scheme <scheme>       The scheme
  --configuration <configuration>
                          The configuration (default: Debug)
  --derived-data <derived-data>
                          The derivedData
  --enable-code-coverage  The enableCodeCoverage
  --enable-clining        The enableClining
  --enable-automatic-package-resolution/--no-enable-automatic-package-resolution
                          Enable automatic package resolution, this flag fix an issue with Tuist, when the project contain a local SPM dependency contain remote dependencies. (default:
                          --enable-automatic-package-resolution)
  --verbose               See some additional information
  -h, --help              Show help information.
```
