#  XcodeBuild Destination command line

## Overview

The command line to test project using `xcodebuild destination`

## Description

```bash
OVERVIEW: Fetch the first available device.

This will print the id of the first available simulator. This result will be used when you will run the test.

USAGE: executor xcodebuild destination simulator [--platform <platform>] [--device-name <device-name>] [--runtime-name <runtime-name>]

OPTIONS:
  --platform <platform>   The device type, default is iPhone (default: iOS)
  --device-name <device-name>
                          The device name
  --runtime-name <runtime-name>
                          The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3"
  -h, --help              Show help information.
```

## Subcommands

### simulator

```bash
➜  $(swift build --show-bin-path)/executor xcodebuild destination simulator --help
OVERVIEW: Fetch the first available device.

This will print the id of the first available simulator. This result will be used when you will run the test.

USAGE: executor xcodebuild destination simulator [--platform <platform>] [--device-name <device-name>] [--runtime-name <runtime-name>]

OPTIONS:
 --platform <platform>   The device type, default is iPhone (default: iOS)
 --device-name <device-name>
                         The device name
 --runtime-name <runtime-name>
                         The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3"
 -h, --help              Show help information.
```
### runtime

```bash
➜  $(swift build --show-bin-path)/executor xcodebuild destination runtime --help
OVERVIEW: Get all available runtime versions.

USAGE: executor xcodebuild destination runtime [--family <family>] [--all] [--verbose]

OPTIONS:
  --family <family>       The product family, default is iPhone.
                          The possible solution is appleTV, appleVision, appleWatch, iPad, iPhone, macOS (default: iPhone)
  --all                   Fetch all devices
  --verbose               The verbose output
  -h, --help              Show help information.
```

### device

```bash
OVERVIEW: Fetch the first available device.

This will print the id of the first available simulator. This result will be used when you will run the test.

USAGE: executor xcodebuild destination simulator [--platform <platform>] [--device-name <device-name>] [--runtime-name <runtime-name>]

OPTIONS:
  --platform <platform>   The device type, default is iPhone (default: iOS)
  --device-name <device-name>
                          The device name
  --runtime-name <runtime-name>
                          The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3"
  -h, --help              Show help information.
```
