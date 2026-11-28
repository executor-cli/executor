#  XcodeBuild export xctrunner command line

## Overview

The command line to test project using `xcodebuild export-xctrunner`

## Description

```bash
OVERVIEW: Export xctrunner aar using custom cli.

This command line work for iOS app's archive.

USAGE: executor xcodebuild export-xctrunner [<path>] --scheme <scheme> [--platform <platform> ...] [--derived-data <derived-data>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--enable-clining] [<arguments> ...] [--verbose] --archive-name <archive-name>

ARGUMENTS:
  <path>                  The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.
  <arguments>

OPTIONS:
  --scheme <scheme>       The scheme
  --platform <platform>   The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device
                          type if needed. (default: iOS)
  --derived-data <derived-data>
                          The derivedData
  --archive-path <archive-path>
                          The archive path
  --export-archive-path <export-archive-path>
                          The export archive path
  --export-options-plist <export-options-plist>
                          The export options plist file
  --enable-clining        The enableClining
  --verbose               See some additional information
  --archive-name <archive-name>
                          The archive name. can be the tag of release archive.
  -h, --help              Show help information.
```

## Example

To use this command-line in real life you can find inspiration from this example:

```bash
executor xcodebuild export-xctrunner --scheme "Markpage-(iOS)-AutomationFarm" --derived-data Derived-Data --verbose --export-archive-path Export --archive-name "1.0.0"
```
