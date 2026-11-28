#  Test command line

## Overview

The `test` command provides tools for test reporting and analysis. It helps extract useful data from test results and convert them into various formats.

## Description

### Main Command

```bash
OVERVIEW: A dedicated tests sub-command tools

USAGE: executor test <subcommand>

OPTIONS:
  -h, --help              Show help information.

SUBCOMMANDS:
  report                  A reporting tool used to extract some useful data.

  See 'executor help test <subcommand>' for detailed help.
```

### Report Subcommand

Extracts test data from `.xcresult` files and converts them to various formats (e.g., JUnit XML).

```bash
OVERVIEW: A reporting tool used to extract some useful data.

USAGE: executor test report [--report-for-type <report-for-type>] <report-path> [--format <format>] [--project-root <project-root>] [--output-path <output-path>] [--name <name>] [--screenshot-path <screenshot-path>]

ARGUMENTS:
  <report-path>           The path folder for DerivedData to find the .xcresult
                          file.
                          (ex: ../ndi/xcodebuilds/DerivedData, the cli will
                          search to find "Run-NDI-*.xcresult" inside the
                          subfolder ./Logs/Test)

OPTIONS:
  -r, --report-for-type <report-for-type>
                          Type of project can be xcode or swift (default: xcode)
  -f, --format <format>   The output format. It can be 'junit'. (default: junit)
  -p, --project-root <project-root>
                          Path to the directory where the project folder is
                          located (default: .)
  -o, --output-path <output-path>
                          Path to the directory where the junit.xml file will
                          be located (default: .)
  -n, --name <name>       The name of file (default: junit.xml)
  -s, --screenshot-path <screenshot-path>
                          The screenshot path, if it is empty the screenshot
                          will be saved inside in project root path
  -h, --help              Show help information.
```

## Examples

### Generate JUnit Report from Xcode Tests

```bash
# Generate JUnit report from xcresult file
executor test report ./DerivedData

# Specify custom output location
executor test report ./DerivedData --output-path ./reports

# Custom report name
executor test report ./DerivedData --output-path ./reports --name test-results.xml
```

### Generate Report from Swift Package Tests

```bash
# Generate report for Swift package tests
executor test report .build/debug --report-for-type swift

# With custom output
executor test report .build/debug --report-for-type swift --output-path ./reports
```

### Include Screenshots

```bash
# Save screenshots to custom path
executor test report ./DerivedData --screenshot-path ./test-screenshots

# Save screenshots to project root
executor test report ./DerivedData --project-root ./MyProject
```

## Sub-Commands

- <doc:test-report-cli>
