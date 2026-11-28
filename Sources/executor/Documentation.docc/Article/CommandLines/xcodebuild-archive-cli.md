#  XcodeBuild Archive command line

## Overview

The command line to archive app project using `xcodebuild archive`

## Discussion:

The scheme is very importent otherwise it will throw an error

```bash
executor xcodebuild archive --scheme "CopyToMarkdownLink" \
    --platform macOS \
    --verbose
```

## Description

```bash
OVERVIEW: Archive iOS, macOS, iPad and watchOS application using cli.

You can use this command to archive iOS, macOS, iPad and watchOS application using cli. It's possible to generate many archive if you specify an array of
platforms.

USAGE: executor xcodebuild archive [<path>] --scheme <scheme> [--platform <platform> ...] [--derived-data <derived-data>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--enable-clining] [<arguments> ...] [--verbose]

ARGUMENTS:
  <path>                  The path to the workspace or project. When not passed, it defaults to any workspace or project in the current directory.
  <arguments>

OPTIONS:
  --scheme <scheme>       The scheme
  --platform <platform>   The devices type, default is iOS. You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept many device type
                          if needed. (default: iOS)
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
  -h, --help              Show help information.
```
