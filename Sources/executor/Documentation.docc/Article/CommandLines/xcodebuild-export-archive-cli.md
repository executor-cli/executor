#  XcodeBuild Export Archive command line

## Overview

The command line to export archive app into `iPA (iOS)` or `App (macOS)` project using `xcodebuild archive`

## Discussion:

The scheme is very importent otherwise it will throw an error.

You must run `executor xcodebuild archive` before this command line otherwise it will fail.

If each platform has a dedicated `export-options-plist` file, you need to create separately a two command-line's one for iOS and other for macOS for example with a dedicated plist file.

```bash
executor xcodebuild exportArchive --scheme "CopyToMarkdownLink" \
    --platform macOS \
    --platform iOS \
    --export-options-plist export_options.plist \
    --verbose
```

An example of plist file example `export_options.plist`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>teamID</key>
    <string>${TEAM_NAME-need-to-change-with-yours}</string>
</dict>
</plist>
```

## Description

```bash
OVERVIEW: Export archive app into iPA or App using custom cli.

This command line work for both iOS and macOS app's archive. you need run `archive` before execute this command.
if you have a custom `exportOptionsPlist` file between iOS and macOS, you must run this cli independently for each platform.

USAGE: executor xcodebuild exportArchive [<path>] --scheme <scheme> [--platform <platform> ...] [--derived-data <derived-data>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--enable-clining] [<arguments> ...] [--verbose]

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
