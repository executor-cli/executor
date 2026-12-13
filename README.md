# Executor

Command-Line utilities for "Intech Consulting project": tests, coverage, documentation, security
(keychain, match) and deployment workflows for Apple projects.

## Installation

### Binary

Download `executor-<target>.tar.gz` (darwin-arm64, darwin-amd64, linux-x86_64, linux-arm64) from the
[GitHub releases](https://github.com/executor-cli/executor/releases), or install it with mise:

```bash
mise use github:executor-cli/executor
```

### Docker

```bash
docker pull ghcr.io/executor-cli/executor:latest
docker run --rm -it ghcr.io/executor-cli/executor:latest executor --help
```

Images are multi-arch (amd64, arm64) and tagged `<version>`, `<major>.<minor>`, `<major>` and `latest`.

### Swift package

Add this package to your Package.swift as dependency and to your target.

```swift
dependencies: [
    .package(
        url: "https://github.com/executor-cli/executor.git",
        from: "1.0.2"
    )
],
targets: [
    .target(name: "App", dependencies: [
        .product(name: "ExecutorCore", package: "executor"),
    ])
]
```

Import in your code

```swift
import ExecutorCore
```

## Links & Documentation

- [Deploy with mise](Sources/executor/Documentation.docc/Article/deploy-mise.md) covers signing audits, TestFlight uploads and macOS notarization. Copy the [example tasks](docs/examples/mise-deploy) into your project.

- [Manual Parsing and Testing | Documentation](https://apple.github.io/swift-argument-parser/documentation/argumentparser/manualparsing/)

## Prerequisites

[Mise](https://mise.jdx.dev/) provisions the Swift toolchain and runs every project task (there is no
Makefile):

```bash
mise install
mise tasks      # list every task
```

### Environment Variables

Copy the `.envrc.dist` template and fill in the required values:

```bash
cp .envrc.dist .envrc
```

| Variable | Description |
|---|---|
| `AWS_ACCESS_KEY_ID` | AWS access key for S3 operations |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key for S3 operations |
| `AWS_S3_ENDPOINT` | Custom S3 endpoint URL |
| `AWS_BUCKET_NAME` | S3 bucket name for certificate/profile storage |
| `ENCRYPTION_SECRET` | Secret used for encryption operations |
| `KEY_PASSWORD` | Password for key management |

## Build

```bash
swift build                  # debug
mise run build               # release
mise run install             # release build installed into ~/.local/bin
swift run executor --help
```

### Check the installed version

Run `executor --version` to print the release version. Replace `executor version` and
`executor version --verbose` in existing scripts. Project version commands under
`executor deploy version` are unchanged.

### Shell completion

`executor` ships an `executor completion <shell>` subcommand that emits an
ArgumentParser-generated completion script (`zsh`, `bash`, or `fish`).

One-shot install for your current shell:

```bash
mise run install_completion       # auto-detect from $SHELL
mise run install_completion zsh   # explicit (or bash)
```

Or generate the script manually and redirect it wherever you want:

```bash
executor completion zsh  > "${ZDOTDIR:-$HOME}/.zsh/completions/_executor"
executor completion bash > "${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/executor"
executor completion fish > ~/.config/fish/completions/executor.fish
```

For zsh, ensure the completion directory is on `fpath` before `compinit`:

```zsh
fpath=("${ZDOTDIR:-$HOME}/.zsh/completions" $fpath)
autoload -Uz compinit && compinit
```

## Docker image (local)

```bash
mise run docker_build   # builds executor:develop from the multi-stage Dockerfile
mise run docker_test    # builds, then runs `executor --help` in the image
```

## Testing

```bash
mise run test            # swift test
mise run test-integration  # executor binary against the projects in Fixtures/
mise run test-coverage   # tests + report + coverage (macOS)
```

## Code Formatting & Linting

Formatting and linting are done by [assay](https://github.com/executor-cli/assay-cli), pinned in `mise.toml`:

```bash
mise run format               # assay format .
mise run lint                 # format check + code lint + documentation lint (CI lint job)
mise run check_code           # assay linter code ./Sources --config-file .swiftlint.yml
mise run check_documentation  # assay linter code ./Sources --config-file .swiftlint-missingdoc.yml
```

## Secret Scanning

[gitleaks](https://github.com/gitleaks/gitleaks), pinned in `mise.toml`, checks that no token, key or password is
committed. Pull requests fail when the commits they add contain a secret:

```bash
mise run check_secrets                       # whole branch history + uncommitted changes
mise run check_secrets --base origin/main    # only the commits after origin/main (what CI runs)
```

Rules and allowlisted test fixtures live in `.gitleaks.toml`. Findings that are already published and handled are
listed by fingerprint in `.gitleaksignore`.

## CI Checks & Release

[semantic-release](https://github.com/semantic-release/semantic-release) uses
Conventional Commits to calculate the next version. A `feat:` increments the minor
version, a `fix:` or `perf:` increments the patch version and `!` or
`BREAKING CHANGE` increments the major version. The local task installs the
locked Node dependencies and previews the current commit without publishing.

```bash
mise run release --dry-run
```

Run **Release Binaries** on `main` to preview a release. To publish, disable
`dry_run` and leave `package_existing` off. If there are releasable commits,
semantic-release updates `CHANGELOG.md`, `README.md` and `Version.swift`, pushes
the release commit directly to `main`, tags it and publishes a GitHub release.
The `RELEASE_TOKEN` needs **Contents: write** and its owner must be allowed to
push directly to `main`. Merging alone never publishes.

Release integration tests are off by default. Enable `run_integration_tests`
to run the macOS and Linux fixture suites before release and again against
native binaries before upload. With the option off, native binaries still
have to report the release version. Push and pull request checks are unchanged.

Only dispatches on `main` can publish. Binaries and images use the exact
commit tagged by semantic-release. To retry packaging, dispatch on `main` with
`package_existing` enabled and `dry_run` disabled. The latest stable release
tag must point to that exact commit.

## Documentation Generation (DocC)

```bash
mise run build_documentations             # into ./public
mise run start_documentation_server       # http://localhost:8000
mise run start_documentation_server --port 9000
```

## CI/CD Pipeline

GitHub Actions workflows (`.github/workflows/`) reuse [ci-shared](https://github.com/amine2233/ci-shared):

| Workflow | Trigger | Description |
|---|---|---|
| `ci.yml` | push / pull request on `main` | Tests on macOS and Linux, lint on pull requests |
| `release-binaries.yml` | manual (dry run by default) | Semantic release, binaries for macOS and Linux, multi-arch image on ghcr.io |
| `pages.yaml` | push on `main` | Builds and publishes DocC documentation to GitHub Pages |
| `secrets.yml` | push / pull request on `main` | Fails when the new commits contain a secret (gitleaks) |

## Contributing

Forks and clones are welcome. If you fix a bug or improve executor, please open a pull request on
[executor-cli/executor](https://github.com/executor-cli/executor) so everyone gets the improvement:

1. Fork the repository and create a branch from `main`.
2. Use [Conventional Commits](https://www.conventionalcommits.org) for commit messages and the pull request title.
3. Run `mise run lint` and `mise run test` before opening the pull request.

Bugs and ideas go to [GitHub issues](https://github.com/executor-cli/executor/issues).

## License

executor is released under the [MIT License](LICENSE).

## Package Dependencies
```mermaid
graph TD;
    executor-->ExecutorCore;
    executor-->TestReport;
    executor-->SwiftPackage;
    executor-->XcodeBuild;
    executor-->DestinationDevices;
    executor-->CodeCoverage;
    executor-->SecurityKit;
    executor-->DeployKit;
    executor-->LoggingKitWrapper;
    TestReportTests-->TestReport;
    SwiftPackage-->ArchiveKit;
    SwiftPackage-->ExecutorCore;
    SwiftPackageTests-->SwiftPackage;
    SwiftPackageTests-->ArchiveKit;
    SwiftPackageTests-->ExecutorCore;
    DestinationDevices-->SemanticVersionKit;
    DestinationDevicesTests-->DestinationDevices;
    XcodeBuild-->ArchiveKit;
    XcodeBuild-->DestinationDevices;
    XcodeBuild-->ExecutorCore;
    XcodeBuild-->LoggingKitWrapper;
    XcodeBuild-->SwiftPackageDescription;
    XcodeBuildTests-->XcodeBuild;
    XcodeBuildTests-->SwiftPackageDescription;
    ExecutorCoreTests-->ExecutorCore;
    CodeCoverage-->ExecutorCore;
    CodeCoverageTests-->CodeCoverage;
    SecurityKit-->ExecutorCore;
    SecurityKit-->LoggingKitWrapper;
    SecurityKitTests-->SecurityKit;
    DeployKit-->ExecutorCore;
    DeployKit-->DestinationDevices;
    DeployKit-->XcodeBuild;
    DeployKit-->SwiftPackage;
    DeployKit-->SecurityKit;
    DeployKit-->ArchiveKit;
    DeployKitTests-->DeployKit;
    SemanticVersionKit-->ExecutorCore;
    SemanticVersionKitTests-->SemanticVersionKit;
    ArchiveKit-->ExecutorCore;
    ArchiveKitTests-->ArchiveKit;
    LoggingKitWrapper-->ExecutorCore;
    SwiftPackageDescription-->ExecutorCore;
    SwiftPackageDescription-->LoggingKitWrapper;
    SwiftPackageDescriptionTests-->SwiftPackageDescription;
```
