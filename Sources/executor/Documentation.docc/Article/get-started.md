# Get Started

Install executor, run your first command, and set up the project for development.

## Overview

executor is a command-line tool for Swift and Xcode projects: tests and reports, code coverage,
DocC documentation, keychain and signing (`security match`), and deployment (`deploy`).

## Install

### mise (recommended)

```bash
mise use github:executor-cli/executor@0.28.5
executor --help
```

Pin it in a project's `mise.toml` so every machine and CI runner uses the same version:

```toml
[tools]
"github:executor-cli/executor" = "0.28.5"
```

### Release binaries

Every [GitHub release](https://github.com/executor-cli/executor/releases) ships one archive per target:
`executor-darwin-arm64.tar.gz`, `executor-darwin-amd64.tar.gz`, `executor-linux-x86_64.tar.gz` and
`executor-linux-arm64.tar.gz`.

```bash
curl -fsSL -o executor.tar.gz \
    https://github.com/executor-cli/executor/releases/download/0.28.5/executor-darwin-arm64.tar.gz
tar -xzf executor.tar.gz -C ~/.local/bin
```

### Docker

The multi-arch image (amd64, arm64) is published on GitHub Container Registry, tagged `<version>`,
`<major>.<minor>`, `<major>` and `latest`:

```bash
docker run --rm -v "$PWD:/work" -w /work ghcr.io/executor-cli/executor:latest executor --help
```

### Swift package

The libraries (`ExecutorCore`, `XcodeBuild`, `SecurityKit`, …) can be used from another package:

```swift
.package(url: "https://github.com/executor-cli/executor.git", from: "0.28.5")
```

## First commands

```bash
executor --version                        # installed version
executor swift test                       # run the tests of a Swift package
executor test report --report-for-type swift ./
executor coverage swift                   # code coverage report
executor xcodebuild docc --platform macOS --output-path public
executor completion zsh > "${ZDOTDIR:-$HOME}/.zsh/completions/_executor"
```

Run `executor help <subcommand>` for the options of each command, or see <doc:cli-reference> for every
command and option.

## Develop executor

The repository uses [mise](https://mise.jdx.dev) for the toolchain and every task. It pins Swift,
[assay](https://github.com/executor-cli/assay-cli) for formatting and linting, and the last released
executor for release, coverage and documentation tasks.

```bash
mise install                    # Swift, assay, executor
mise tasks                      # list every task
mise run build                  # release build
mise run test                   # swift test
mise run lint                   # format check + code and documentation lint (assay)
mise run format                 # assay format .
mise run build_documentations   # DocC into ./public
mise run generate_cli_reference # regenerate the command line reference
mise run install                # install into ~/.local/bin
mise run docker_build           # build the executor:develop image
```

## Release

Releases follow [Conventional Commits](https://www.conventionalcommits.org): `feat:` bumps the minor
version, `fix:` and `perf:` the patch version, and `!` or `BREAKING CHANGE` the major version.
Run **Release Binaries** on `main` with `dry_run` enabled to preview the next version.
Disable it to prepare the version and changelog in a pull request. After merging,
dispatch again on `main` to publish the tested commit, binaries and Docker image.

```bash
mise run release --dry-run   # local preview
```
