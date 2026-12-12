#  Swift command line

## Overview

Use `executor swift build`, `test` or `export executable` to build, test or package a Swift project.

With `--verbose`, Executor logs step names for Swift commands and archive creation.
Failures identify the step even without verbose mode. Diagnostics in `app.log` omit
command arguments, paths and tool output. Swift still prints its own output and
writes the raw `log.log` report input. Treat that file and compiler output as sensitive.

## Description

```bash
OVERVIEW: Swift command line to extract useful informations.

USAGE: executor swift <subcommand>

OPTIONS:
  -h, --help              Show help information.

SUBCOMMANDS:
  test                    Test swift code using custom cli.

  See 'executor help swift <subcommand>' for detailed help.
```

## Sub-Commandes

- <doc:swift-test-cli>
