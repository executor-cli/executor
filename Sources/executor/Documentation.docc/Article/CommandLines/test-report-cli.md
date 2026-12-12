#  Test Report command line

## Overview

Use `executor test report --verbose` to trace discovery, conversion and writing on stderr. The command appends step names to `app.log` when writable. It omits paths and test contents from diagnostics.

## Description

```bash
OVERVIEW: A reporting tool used to extract some useful data.

USAGE: executor test report [--report-for-type <report-for-type>] <report-path> [--format <format>] [--project-root <project-root>] [--output-path <output-path>] [--name <name>] [--screenshot-path <screenshot-path>] [--verbose]

ARGUMENTS:
  <report-path>           The path folder for DerivedData to find the .xcresult file.
                          (ex: ../ndi/xcodebuilds/DerivedData, the cli will search to find
                          "Run-NDI-*.xcresult" inside the subfolder ./Logs/Test)

OPTIONS:
  -r, --report-for-type <report-for-type>
                          Type of project can be xcode or swift (default: xcode)
  -f, --format <format>       The output format. It can be 'junit'. (default: junit)
  -p, --project-root <project-root>
                          Path to the directory where the project folder is located (default:
                          .)
  -o, --output-path <output-path>
                          Path to the directory where the junit.xml file will be located
                          (default: .)
  -n, --name <name>       The name of file (default: junit.xml)
  -s, --screenshot-path <screenshot-path>
                          The screenshot path, if it is empty the screenshot will be saved
                          inside in project root path
  --verbose               Show report generation steps on stderr.
  -h, --help              Show help information.
```
