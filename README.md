# Executor

## Installation

Add this package to your Package.swift as dependency and to your target.

```swift
dependencies: [
    .package(
        url: "https://gitlab.com/intech-consulting-app/shared/exector.git",
        from: "0.28.5"
    )
],
targets: [
    .target(name: "App", dependencies: [
        .product(name: "ExecutorCore", package: "exector"),
    ])
]

```

Import in your code

```swift
import ExecutorCore
```

## Links & Documentation

This section contains links to the documentation and other resources related to the project.

Command-Line utilities for "Intech Consulting project"

- [Manual Parsing and Testing | Documentation](https://apple.github.io/swift-argument-parser/documentation/argumentparser/manualparsing/)

## Prerequisites

### Tool Version Management (Mise)

[Mise](https://mise.jdx.dev/) is used to manage tool versions. Install it first, then bootstrap the project tools:

```bash
make mise_install
```

### Mint (Swift Package Installer)

[Mint](https://github.com/yonaskolb/Mint) is used to install and run Swift CLI packages. Bootstrap it with:

```bash
make mint_bootstrap
```

### Environment Variables

Copy the `.envrc.dist` template and fill in the required values:

```bash
cp .envrc.dist .envrc
```

| Variable | Description |
|---|---|
| `TAG` | Version tag for releases |
| `GITLAB_API_TOKEN` | GitLab API access token |
| `GITLAB_GIT_CLONE_TOKEN_READ` | GitLab personal access token with `read_registry` permissions |
| `AWS_ACCESS_KEY_ID` | AWS access key for S3 operations |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key for S3 operations |
| `AWS_S3_ENDPOINT` | Custom S3 endpoint URL |
| `AWS_BUCKET_NAME` | S3 bucket name for certificate/profile storage |
| `ENCRYPTION_SECRET` | Secret used for encryption operations |
| `KEY_PASSWORD` | Password for key management |

## Build

### Build locally (debug)

```bash
swift build
# or
make build
```

### Build release

```bash
make build_release
```

### Run the CLI

```bash
swift run executor --help
```

### Shell completion

`executor` ships an `executor completion <shell>` subcommand that emits an
ArgumentParser-generated completion script (`zsh`, `bash`, or `fish`).

One-shot install for your current shell:

```bash
make install_completion                # auto-detect from $SHELL
make install_completion SHELL_NAME=zsh # explicit (or SHELL_NAME=bash)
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

Completion needs the `executor` binary on `PATH` to resolve dynamic file/dir
hints — pick whichever distribution mechanism you prefer (`mise`, `mint`,
Homebrew, or a copy of `.build/release/executor` into `~/.local/bin`).

## Docker

### Fetch executor images

```bash
docker login registry.gitlab.com -u amine2233 -p $GITLAB_GIT_CLONE_TOKEN_READ
# GITLAB_GIT_CLONE_TOKEN_READ needs to be set as an environment variable before running the script.
# GITLAB_GIT_CLONE_TOKEN_READ is the GitLab personal access token with read_registry permissions.

docker pull registry.gitlab.com/intech-consulting-app/shared/executor:0.17.2

# to enter into the container
docker run -it registry.gitlab.com/intech-consulting-app/shared/executor:0.17.2 bash
```

### Build executor images locally

```bash
make build_docker_development_image
```

This builds a Docker image tagged `executor:develop` using the multi-stage `Dockerfile` (Swift 6.1 builder + slim runtime).

### Test a remote executor image

```bash
make build_docker_remote_image
```

### Build inside a Docker container (without creating an image)

```bash
make build_inside_docker
```

This mounts the current directory into a Swift Docker container and runs `swift build`. Useful for testing Linux builds on macOS.

You can override the Swift version:

```bash
make build_inside_docker DOCKER_SWIFT_VERSION=swift:6.0
```

## Testing

### Run tests locally

```bash
make test-local
```

This runs tests with code coverage enabled and generates a test report.

### Run full test suite (with coverage report)

```bash
make test
```

This runs:
1. Swift tests with code coverage
2. Test report generation
3. Swift coverage analysis

### Run tests inside Docker

```bash
make test_docker_local
```

### Run tests directly with SPM

```bash
swift test
swift test --enable-code-coverage
```

## Code Formatting & Linting

The `format` and `linting` / `linter` commands (and the `Format` / `LinterKit` modules) have been removed from executor and moved to [assay](https://github.com/executor-cli/assay-cli). assay is pinned in `mise.toml` and run through mise tasks:

```bash
make format               # mise run format               -> assay format .
make check_format         # mise run check_format         -> format, then git diff --exit-code
make check_documentation  # mise run check_code_documentation -> assay linter documentation ./Sources
make check_code           # mise run check_code           -> assay linter code ./Sources
```

## CI Checks & Release

The `check-ci` and `release` commands live in [ci-release](https://github.com/executor-cli/ci-release-cli), with the same names and options: `executor check-ci …` becomes `ci-release check-ci …`, and `executor release package …` becomes `ci-release release package …`.

## Documentation Generation (DocC)

### Build documentation

```bash
make build_documentations
```

This generates DocC documentation for all library targets (ExecutorCore, XcodeBuild, CodeCoverage, DeployKit, SecurityKit, etc.).

### Build documentation (beta multi-platform)

```bash
make build_documentations_beta
```

### Serve documentation locally

```bash
make start_documentation_server
```

Documentation will be available at `http://localhost:8000`. Override the port:

```bash
make start_documentation_server SERVER_PORT=9000
```

## Build Executable Binary

```bash
make build_executable
```

This exports a signed executable binary using the executor's `swift export executable` command.

## GitLab Labels

### Create or update labels

```bash
make labels_create
```

Requires `GITLAB_API_TOKEN` and creates/updates project labels on GitLab.

## CI/CD Pipeline

The GitLab CI pipeline (`.gitlab-ci.yml`) includes the following stages:

| Job | Description |
|---|---|
| `swiftcli-test-linux` | Runs Swift tests on Linux |
| `swiftcli-test` | Runs Swift tests on macOS |
| `swiftcli-semantic-release` | Automated semantic versioning and changelog |
| `pages` | Builds and publishes DocC documentation to GitLab Pages |
| `swiftcli-deploy-binaries-macos` | Builds and deploys macOS binaries |
| `swiftcli-deploy-binaries-linux` | Builds and deploys Linux binaries |

The pipeline uses reusable CI components from `intech-consulting-app/dev-tools/swift-cli/`.

## Makefile Variables

Key variables that can be overridden:

| Variable | Default | Description |
|---|---|---|
| `DOCKER_SWIFT_VERSION` | `swift:6.1` | Swift Docker image for builds |
| `DOCKER_EXECUTABLE_VERSION` | `registry.gitlab.com/.../executor:0.17.1` | Executor Docker image |
| `HOSTING_BASE_PATH` | `""` | Base path for hosted documentation |
| `OUTPUT_PATH` | `""` | Output path for documentation |
| `DERIVED_DATA_PATH` | `DerivedData` | Xcode derived data path |
| `SERVER_PORT` | `8000` | Local documentation server port |
| `GITLAB_PROJECT_ID` | `59401085` | GitLab project ID |
| `GITLAB_API_URL` | `https://gitlab.com` | GitLab API base URL |

Override example:

```bash
make build_inside_docker DOCKER_SWIFT_VERSION=swift:6.0
make start_documentation_server SERVER_PORT=9000
```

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
