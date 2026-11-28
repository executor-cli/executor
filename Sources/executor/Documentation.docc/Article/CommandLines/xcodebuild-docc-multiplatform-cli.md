#  XcodeBuild Docc Multiplatform command line

## Overview

The command line to generate multi-platform documentation using `xcodebuild docc`

## Description

```bash
OVERVIEW: Generate multi-platform documentation using custom cli.

USAGE: executor xcodebuild docc-multiplatform [<path>] [--scheme <scheme>] [--configuration <configuration>] [--platform <platform>] [--derived-data <derived-data>] [--enable-code-coverage] [<arguments> ...] [--output-path <output-path>] [--hosting-base-path <hosting-base-path>] [--filter-scheme <filter-scheme> ...] [--verbose]

ARGUMENTS:
  <path>                  The path to the workspace or project. When not passed, it defaults
                          to any workspace or project in the current directory.
  <arguments>

OPTIONS:
  --scheme <scheme>       The scheme
  --configuration <configuration>
                          The configuration (default: Debug)
  --platform <platform>   The devices types, default is iOS (default: iOS) 
                          The option can be macOS, watchOS, iPadOS, tvOS
  --derived-data <derived-data>
                          The derivedData
  --output-path <output-path>
                          The location where docc writes the transformed archive.
                          If no output-path is provided, docc will perform an in-place
                          transformation of the provided DocC Archive
  --hosting-base-path <hosting-base-path>
                          The base path your documentation website will be hosted at.
                          For example, to deploy your site to
                          'example.com/my_name/my_project/documentation' instead of
                          'example.com/documentation', pass '/my_name/my_project' as the base
                          path.
  --filter-scheme <filter-scheme>
                          filter schemes
  --verbose               See some additional information
  -h, --help              Show help information.
```
