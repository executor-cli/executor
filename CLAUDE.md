# Executor - Architecture Overview

## Project Summary

**Executor** is a comprehensive Swift command-line utility tool designed for the "Intech Consulting project". It serves as a multi-purpose build and deployment system for iOS applications, providing functionality for testing, documentation generation, code coverage analysis, security operations, and deployment workflows.

**Project Type**: Standalone CLI Tool (Command-Line Executable)
**Language**: Swift 5.0+ (Swift 6.0 compatible)
**Minimum macOS Version**: 13.0
**Status**: Active development with version management and Docker support

## Architecture Overview

### High-Level Architecture Pattern

Executor follows a **modular command-based architecture** using Swift's `ArgumentParser` framework. The application is structured as a hierarchical command tree with:

1. **Main Entry Point** (`Executor` struct) - Contains main subcommands
2. **Command Modules** - Specialized command groups (Tests, Security, etc.)
3. **Core Libraries** - Reusable components and utilities (`ExecutorCore`, XcodeBuild services, etc.)
4. **Service Layer** - Domain-specific services for handling operations
5. **Configuration Layer** - Configurator pattern for building complex command-line arguments

### Key Design Patterns Used

- **Command Pattern**: Commands implemented as Swift structs conforming to `ParsableCommand` or `ParsableCommandEmpty`
- **Builder/Configurator Pattern**: `ArgumentConfigurator` and configuration services build complex argument strings
- **Thenable Pattern**: Chainable configuration methods for fluent API design
- **Factory Pattern**: Factory classes for creating appropriate service implementations
- **Protocol-Based Abstraction**: Services defined as protocols with multiple implementations
- **Dependency Injection**: Constructor-based dependency injection throughout

## Main Entry Points

### Primary Entry Point: `/Sources/executor/Executor.swift`

The main executable structure:

```swift
@main
struct Executor: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        abstract: "A Swift command-line tool",
        version: ExecutorVersion.version,
        subcommands: [
            CodeCoverageCommands.self,
            Completion.self,
            DGraph.self,
            Security.self,
            Swift.self,
            Tests.self,
            Xcode.self,
            XcodeDeploy.self
        ]
    )
}
```

Use `executor --version` to print the release version.

### Top-Level Commands

1. **`coverage`** - Code coverage analysis and reporting
2. **`completion`** - Shell completions
3. **`dgraph`** - Package dependency graphs
4. **`security`** - Certificates and provisioning
5. **`swift`** - Swift package and build commands
6. **`test`** - Test reporting
7. **`xcodebuild`** - Xcode build operations
8. **`deploy`** - Deployment and project version management

`check-ci` and `release` live in ci-release (github.com/executor-cli/ci-release-cli); do not re-add
them here.

## Directory Structure & Organization

```
executor/
├── Sources/
│   ├── executor/                          # Main executable target
│   │   ├── Executor.swift                 # Main entry point
│   │   ├── CodeCoverage/                  # Code coverage command
│   │   ├── Documentation.docc/            # Swift documentation catalog
│   │   ├── Extensions/                    # Utility extensions
│   │   ├── Security/                      # Security operations command
│   │   ├── Swift/                         # Swift package operations
│   │   ├── Tests/                         # Test execution command
│   │   ├── Version/                       # Release version constant
│   │   ├── XcodeBuild/                    # Xcode build operations
│   │   └── XcodeDeploy/                   # Deployment operations
│   │
│   ├── ExecutorCore/                      # Core utilities library
│   │   ├── AbsoluthPath.swift             # Path utilities
│   │   ├── ArchiveService/                # File archiving service
│   │   ├── Configurator/                  # Configuration builders
│   │   │   ├── ArgumentConfigurator.swift # Protocol for arg building
│   │   │   ├── EnvironmentConfigurator.swift
│   │   │   └── Thenable.swift             # Chainable API protocol
│   │   ├── EnvironmentVariables.swift     # Environment var utilities
│   │   ├── FatalError.swift               # Error handling
│   │   ├── Glob/                          # Glob pattern matching
│   │   └── Services/                      # Generic services
│   │
│   ├── XcodeBuild/                        # Xcode build operations
│   │   ├── XcodeBuild.swift               # Main runner
│   │   ├── Configurator/                  # Build configuration builders
│   │   ├── Extensions/                    # Path and sequence utilities
│   │   ├── Models/                        # Data models (XcodeBuildType, parameters)
│   │   ├── XcodeBuildDocumentationServices/ # Doc generation services
│   │   ├── XcodeBuildRunners/             # Build execution runners
│   │   └── XcodeBuildServices/            # Build services
│   │
│   ├── TestReport/                        # Test result reporting
│   │   ├── TestReportFormat.swift
│   │   ├── JunitXML.swift                 # JUnit XML parsing
│   │   └── JunitXMLSwift.swift
│   │
│   ├── CodeCoverage/                      # Code coverage analysis
│   │   ├── CodeCoverageFactory.swift
│   │   ├── CodeCoverageService/           # Coverage service implementations
│   │   │   ├── CodeCoverageCodecov.swift  # Codecov integration
│   │   │   ├── CodeCoverageLLVMCov.swift  # LLVM coverage
│   │   │   └── CodeCoverageXcode.swift    # Xcode coverage
│   │   ├── CommandRunnerService/          # Command execution
│   │   ├── Models/                        # Coverage data models
│   │   └── ReportFormater.swift           # Coverage report formatting
│   │
│   ├── DestinationDevices/                # iOS device/simulator handling
│   │   └── Models/                        # Device models
│   │
│   ├── SecurityKit/                       # Security operations
│   │   └── Extensions/                    # Security extensions
│   │
│   ├── DeployKit/                         # Deployment operations
│   │   ├── AppleAPITokenOperation/        # Apple API signing
│   │   ├── NotaryToolOperation/           # Notarization
│   │   ├── SentryOperation/               # Sentry integration
│   │   ├── StaplerOperation/              # Code signing
│   │   └── DeployService/                 # Deployment orchestration
│   │
│   ├── SwiftPackage/                      # Swift package utilities
│   ├── SwiftPackageDescription/           # Package.swift parsing
│   └── [Other modules]
│
├── Tests/                                 # Test targets
│   ├── XcodeBuildTests/
│   │   ├── ConfiguratorTests/
│   │   ├── Models/
│   │   ├── Mocking/                       # Mock objects
│   │   └── Resources/                     # Test fixtures
│   ├── CodeCoverageTests/
│   │   ├── Mocks/
│   │   └── Resources/
│   ├── DestinationDevicesTests/
│   ├── ExecutorCoreTests/
│   └── [Other test modules]
│
├── Configuration Files:
├── Package.swift                          # Swift Package Manager manifest
├── Dockerfile                             # Docker container build
├── .github/workflows/                     # GitHub Actions (ci, release-binaries, pages)
├── .github/scripts/                      # Release tooling and CI helpers
├── mise.toml                              # Toolchain + every task (build, test, lint, release)
├── Package.resolved                       # Locked dependency versions
├── .editorconfig                          # Editor configuration
├── .gitignore                             # Git ignore rules
├── CHANGELOG.md                           # Version history
└── README.md                              # Project documentation
```

## Key Directories and Their Purposes

### `/Sources/executor/`
- **Purpose**: Main executable target containing top-level command definitions
- **Contents**: Command groups (Tests, Security, etc.) and their subcommands
- **Pattern**: Each command directory has a main Swift file and Sub-Commands/SubCommands subdirectory

### `/Sources/ExecutorCore/`
- **Purpose**: Shared core functionality and utilities used across all modules
- **Key Components**:
  - `Glob/` - File pattern matching utilities
  - `ArchiveService/` - File compression and archiving
  - `Configurator/` - Command-line argument building patterns
  - `Services/` - Generic file and folder creation services

### `/Sources/XcodeBuild/`
- **Purpose**: Xcode build operations and orchestration
- **Key Components**:
  - `XcodeBuildRunners/` - Execute build operations
  - `Configurator/` - Build argument configuration
  - `Models/` - Data structures for build parameters
  - `XcodeBuildDocumentationServices/` - DocC documentation generation

### `/Sources/CodeCoverage/`
- **Purpose**: Code coverage analysis and reporting
- **Implementations**:
  - Xcode coverage parser
  - LLVM coverage parser
  - Codecov integration
  - Swift package coverage (SPM)

### `/Sources/SecurityKit/`
- **Purpose**: Security and signing operations
- **Features**: Remote file storage, AWS S3 integration, encryption

### `/Sources/DeployKit/`
- **Purpose**: Application deployment automation
- **Operations**:
  - Apple API token generation
  - Notary tool integration
  - Sentry crash reporting
  - Code signing with stapler
  - iTunes Transporter

### `/Tests/`
- **Purpose**: Unit and integration tests
- **Pattern**: Mirrors source structure with `*Tests` suffix
- **Test Count**: 33 test Swift files, ~1,257 lines of test code
- **Framework**: XCTest with fixture-based testing

## Important Patterns and Conventions

### 1. Command Structure Pattern

All commands follow a consistent pattern:

```swift
struct CommandName: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "command-name",
        abstract: "Description",
        subcommands: [SubCommand1.self, SubCommand2.self]
    )

    @Argument(help: "...") var argument: Type
    @Option(help: "...") var option: Type = "default"

    func run() throws { ... }
}
```

### 2. Configurator/Builder Pattern

For complex argument building:

```swift
protocol ArgumentConfigurator: Thenable {
    var arguments: [String] { get set }
    func build() throws -> [String]
    func setValue(_ value: String, forKey key: String) -> Self
    // Chainable methods
}
```

Usage:
```swift
let args = try configurator
    .setType(.test)
    .setValue("iPhone 14", forKey: "destination")
    .build()
```

### 3. Service Factory Pattern

Services use factories for instantiation:

```swift
// Protocol defines interface
public protocol CodeCoverageService { ... }

// Factory creates appropriate implementation
class CodeCoverageFactory {
    static func create(...) -> CodeCoverageService { ... }
}
```

### 4. Protocol-Based Abstraction

Heavy use of protocols for flexibility:

- `ArchiveService` - Abstract archiving operations
- `CodeCoverageService` - Abstract coverage reporting
- `CommandLineKit` - Abstract command execution

### 5. Resource Bundling

Resources embedded in targets via Package.swift:

```swift
resources: [
    .copy("Resources/create.sh"),
    .copy("Resources/template.txt")
]
```

### 6. Naming Conventions

- **Commands**: PascalCase (`Tests`, `Security`)
- **Options**: camelCase with hyphens in CLI (`--swift-version`)
- **Models**: Descriptive nouns (`XcodeBuildType`, `SwiftCoverageReport`)
- **Services**: Verb+Noun pattern (`CodeCoverageService`, `ArchiveService`)

### 7. Error Handling

- Throwing functions with custom error enums
- `FatalError.swift` for terminal error handling
- Error propagation through layers

### 8. File Organization

- Main command file at module root
- Sub-commands in `Sub-Commands/` or `SubCommands/` subdirectory
- Models in `Models/` subdirectory
- Service implementations in dedicated directories

## Build System and Configuration

### Swift Package Manager (SPM)

**Package.swift** defines:
- **Minimum Swift Version**: 6.0
- **Platforms**: macOS 13.0+
- **Product**: Executable named "executor"
- **Language Mode**: Swift 5.0

### Build Commands

All build automation lives in `mise.toml` (there is no Makefile):

```bash
mise run build                # Release build
mise run build-release        # Distribution build (static stdlib on Linux), used by CI
mise run install              # Build + install to ~/.local/bin
mise run docker_build         # Build the Docker image (executor:develop)
mise run build_documentations # Build DocC documentation into ./public
mise tasks                    # List every task
```

### Docker Build

**Dockerfile** provides:
- Multi-stage build (`swift:6.4.2-noble` builder, `ubuntu:24.04` runtime)
- Statically linked Swift stdlib, SwiftPM caches kept in build cache mounts
- Published multi-arch to `ghcr.io/executor-cli/executor` by the release workflow

### Tool Version Management

**Mise** (`mise.toml`) pins in `[tools]` the Swift toolchain (`swift = "6.4.3"`) and
`github:executor-cli/assay-cli` 1.1.6 (format, check_code, check_documentation, lint) and
`github:executor-cli/executor` 0.28.5, the last released binary (release, title check, coverage, docs).

### Code Style & Linting

**EditorConfig** (.editorconfig):
```
[*.swift]
indent_style = space
indent_size = 4
tab_width = 4
max_line_length = 110
trim_trailing_whitespace = true
```

**Code Quality Tools**:
- assay (`github:executor-cli/assay-cli`, pinned in `mise.toml`) for code formatting and linting — the former `format` / `linting` commands and the `Format` / `LinterKit` modules were moved there

## Dependencies

### Direct External Dependencies

**Core Dependencies** (from Package.swift):

1. **swift-argument-parser** (1.2.0+) - CLI argument parsing
2. **XCResultKit** (1.2.2+) - Xcode result file parsing
3. **Files** (4.2.0+) - File system operations
4. **Testify** (1.2.0 exact) - Testing utilities
5. **xcbeautify** (3.1.0 exact) - Xcode output beautification (only `XCBeautifier` and `Renderer` are public)
6. **Path** (0.3.8 exact) - Path manipulation
7. **swift-nio-ssl** (2.32.0+) - TLS/SSL support

**Own packages** (public, github.com/amine2233):

1. **swift-remote-files-storage** (1.0.1+) - AWS S3 file operations
2. **swift-logger-kit** (1.0.0+) - logging; its `LoggingKitWrapper` product provides `LoggerWrapper` and
   `LoggerWrapperFactory.makeLoggerKitForCLI(for:verbose:)`. Log with `logger.info(for: Self.self, message:)`.
   Every requirement of `LoggerWrapper` has a same-signature default in the protocol extension, so a
   conformer that misses one still compiles and then recurses forever: implement all 14 methods.

**swift-command-line-kit** (1.1.0 exact, GitHub) - async command execution. Run commands with
`try await CommandRunner.run(.init(executable, arguments: [...]))`: one argument per token, never through
`zsh -c`, so values need no shell quoting. A failure throws `CommandError.nonZeroExit(result)`. The
internal `CommandLineKitExtensions` target makes `"\(error)"` print the command's stderr and adds
`CommandError.failureOutput`; link it from every target that runs commands.

No dependency is private: SwiftPM resolves everything without credentials.

### Dependency Structure

Dependencies are carefully scoped to targets:
- `ExecutorCore` uses minimal dependencies (only Path)
- `XcodeBuild` uses swift-command-line-kit and Files
- `SecurityKit` uses swift-remote-files-storage and NIOSSL
- `TestReport` uses XCResultKit and Testify

## Testing Setup

### Test Organization

```
Tests/
├── *Tests/                    # Test targets
│   ├── Mocks/               # Mock objects
│   ├── Mocking/             # Mocking utilities
│   ├── Resources/           # Test fixtures and data
│   └── *Tests.swift         # Test files
```

### Test Statistics

- **Test Files**: 33 Swift test files
- **Test Code**: ~1,257 lines (CodeCoverageTests largest at 33 files)
- **Test Framework**: XCTest (native Swift testing)
- **Fixtures**: Binary archives, xcresult files, JSON coverage reports

### Test Targets

1. **XcodeBuildTests** - Build configuration and execution
   - Includes `.zip` iOS application fixtures
2. **CodeCoverageTests** - Coverage parsing and reporting
   - JSON and xcresult fixtures
3. **DestinationDevicesTests** - Device/simulator handling
4. **ExecutorCoreTests** - Core utility functions
5. **TestReportTests** - Test result parsing
   - Includes xcresult archives

### Running Tests

```bash
mise run test                 # swift test
mise run test-coverage        # Tests + report + coverage (macOS)
mise run test-integration     # executor binary against Fixtures/ (Tests/IntegrationTests)
```

### Fixture integration suite

`Tests/IntegrationTests` runs the built `executor` binary on copies of the projects in `Fixtures/`
(`Fixtures/README.md` lists them and the `FIXTURE_FAIL` / `FIXTURE_BUILD_ERROR` / `FIXTURE_WARNING`
switches). It only runs with `EXECUTOR_INTEGRATION_TESTS=1`, so plain `swift test` skips it. Every
command change needs a passing and a failing-path case there; failure cases must also check the
reason (message in the output), not only a non-zero exit. The Xcode fixture is generated: edit
`project.yml`, then `mise run fixtures_generate`. Plan and remaining work: issue #31.

The release is gated on it: **Release Binaries** first calls the Integration workflow (macOS + Linux)
and only then tags; each built binary (darwin-arm64, linux-x86_64, linux-arm64) is then run through the
suite (`EXECUTOR_BIN` = the packaged binary, `EXECUTOR_EXPECTED_VERSION` = the tag) before it is
uploaded. A known bug is marked `withKnownIssue("#<issue>: …")` instead of being skipped.

## CI/CD Configuration

### GitHub Actions (`.github/workflows/`)

Build and test workflows call the reusable workflows of `amine2233/ci-shared`, which only set up runners and run
the mise tasks above (keep the task names stable: `test`, `test-coverage`, `lint`, `build-release`,
`release`, `build_documentations`, `check_merge_request_title`).

1. **`ci.yml`** — on push / pull request to `main`: tests on macOS and Linux, `lint` on pull requests.
2. **`release-binaries.yml`** — manual (`workflow_dispatch`, dry run by default): uses semantic-release via
   `.github/scripts/release.mjs` to commit the version directly to `main` and publish the release. It attaches
   `executor-<target>.tar.gz` (binary + `executor_XcodeBuild` bundle) for darwin-amd64/arm64 and
   linux-x86_64/arm64 from its own matrix, then publishes the
   multi-arch image `ghcr.io/executor-cli/executor:<version>` (+ `<major>.<minor>`, `<major>`, `latest`).
3. **`pages.yaml`** — on push to `main`: builds DocC and publishes to GitHub Pages.
4. **`secrets.yml`** — on push / pull request to `main`: `mise run check_secrets --base <ref>` runs gitleaks
   on the new commits only (config `.gitleaks.toml`, known findings in `.gitleaksignore`).

### Local CI Simulation

```bash
mise run lint                # Format check + code lint + documentation lint (assay)
mise run check_format        # Format via assay, then git diff --exit-code
mise run check_code          # Code linting
mise run check_documentation # Documentation linting
mise run check_secrets       # Secret scanning (gitleaks)
```

### Manual Release Verification (Smoke Scripts)

Not wired into CI — they exercise real macOS keychains / S3 and are run by hand before a release:

```bash
mise run check_match_s3_fetch [--bundle-id …] [--type …]  # `security match install remote-storage` end-to-end against a throwaway keychain (requires AWS_* + ENCRYPTION_SECRET + P12_PASSWORD)
```

The scripts live in `.github/scripts/check_*.sh`. Each script is idempotent and safe to re-run.

## Deployment and Release Process

### Release Workflow

1. Merge conventional commits into `main` (`feat:` → minor, `fix:`/`perf:` → patch, `!` → major).
2. Run the **Release Binaries** workflow (first with `dry_run`, then without).
3. It tags, updates `CHANGELOG.md` / `README.md` / `Version.swift`, creates the GitHub release with
   binaries, and pushes the Docker image to ghcr.io.

### Deployment Operations

**DeployKit** provides:
- **Notarization**: macOS app signing and notarization
- **Sentry Integration**: Crash reporting setup
- **Code Signing**: Certificate and provisioning management
- **iTunes Transporter**: App Store submission
- **Security**: Encryption and key management

## Key Technical Characteristics

### Code Statistics

- **Source Files**: 139 Swift files (~10,960 lines)
- **Test Files**: 33 Swift files (~1,257 lines)
- **Test Ratio**: ~1:9 (tests to source)
- **Modules**: 13+ specialized modules

### Architecture Strengths

1. **Modularity** - Each command is self-contained
2. **Reusability** - Core libraries shared across commands
3. **Extensibility** - Easy to add new commands/subcommands
4. **Testability** - Service protocols enable mocking
5. **Type Safety** - Strong typing throughout
6. **Documentation** - DocC catalog in Sources

### Notable Dependencies

- **ArgumentParser**: Modern, type-safe CLI framework
- **Swift NIO**: Async networking foundation
- **Soto**: AWS SDK for S3 integration
- **XCResultKit**: Xcode result file parsing

### Platform Support

- **Primary**: macOS 13.0+
- **Secondary**: Linux (via Docker)
- **Swift**: 5.0 and 6.0+
- **Build**: Swift Package Manager

## Development Workflow

### Local Setup

```bash
mise install                 # Toolchain
mise run build
swift run executor --help
mise run test
mise run check_documentation
```

### Pre-commit Requirements

- Documentation linting passes
- Merge request title validated
- All tests pass with coverage

### Common Development Commands

```bash
swift build                           # Debug build
swift run executor <command> <args>   # Run command
swift test                            # Run tests
mise run format                       # Format code (assay)
mise run check_documentation          # Lint docs
```

### Shell autocompletion

The CLI exposes a `completion` subcommand that prints an ArgumentParser-generated
completion script for the chosen shell:

```bash
executor completion zsh
executor completion bash
executor completion fish
```

For a one-shot install of the script into the standard location for the current
shell, use the mise task (zsh + bash only — fish users redirect manually):

```bash
mise run install_completion       # detect shell from $SHELL
mise run install_completion zsh   # explicit
```

For zsh the script lands at `${ZDOTDIR:-$HOME}/.zsh/completions/_executor`; the
installer prints the `fpath` + `compinit` snippet to add to `.zshrc` if it isn't
already wired up. For bash it lands at
`${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/executor`.

## Configuration Management

### Environment Variables

Key env vars (from `.envrc.dist`):

```bash
TAG="0.1.1"                          # Version tag
GITLAB_API_TOKEN=""                  # GitLab API access
AWS_ACCESS_KEY_ID=""                 # AWS credentials
AWS_SECRET_ACCESS_KEY=""
AWS_S3_ENDPOINT=""                   # S3 configuration
AWS_BUCKET_NAME=""
ENCRYPTION_SECRET=""                 # Security encryption
KEY_PASSWORD=""                       # Key management
```

### Configuration Files

- **.editorconfig**: Editor settings (110 char line limit)
- **.gitignore**: Git ignore patterns (build artifacts, xcuserdata, etc.)
- **Package.swift**: SPM configuration with all dependencies
- **.swiftpm/**: Xcode Swift PM workspace configuration
- **.vscode/**: VS Code editor settings

## Documentation

### DocC Catalog

- **Location**: `/Sources/executor/Documentation.docc/`
- **Contents**:
  - Main article (executor.md)
  - Articles/ - Detailed guides
  - Resources/ - Images and assets
- **Build**: `mise run build_documentations`
- **Serve**: `mise run start_documentation_server`

### Generated Documentation

- Automatic DocC generation for all public types
- Swift doc comments throughout codebase
- Architecture documentation in source code

---

## Quick Reference

### Most Important Files

1. `/Sources/executor/Executor.swift` - Main entry point
2. `/Sources/ExecutorCore/Configurator/` - Builder patterns
3. `/Package.swift` - All dependencies and targets
4. `/mise.toml` - All build, test, lint and release tasks
5. `/.github/workflows/` - CI/CD pipeline

### Key Modules to Know

- **ExecutorCore**: Utilities and base patterns
- **XcodeBuild**: Xcode build operations
- **CodeCoverage**: Coverage analysis
- **SecurityKit**: Security operations
- **DeployKit**: Deployment automation

### How to Add a New Command

1. Create new directory in `/Sources/executor/NewCommand/`
2. Create `NewCommand.swift` with ParsableCommand struct
3. Add subcommands in `Sub-Commands/` subdirectory
4. Update main `Executor.swift` to include new command
5. Create corresponding test directory in `/Tests/`
6. Add target to `Package.swift`

### How to Add a New Service

1. Define protocol in appropriate library (e.g., ExecutorCore)
2. Create implementation struct
3. Add factory for instantiation
4. Use dependency injection in commands
5. Add unit tests with mocks

---

## Parallel / Multi-Agent Work via Git Worktrees

Use this when you want one Claude session (or sub-agent) to work on a branch
while another keeps the main checkout free for the human, with no `git stash`
juggling and isolated `.build/` / `DerivedData/` caches per worktree.

### Layout

Worktrees live as **siblings** of the main checkout, grouped under one parent:

```
shared/
├── executor/                  ← main checkout (this repo)
└── executor-worktrees/
    ├── feature-foo/           ← branch "feature/foo" (slash → dash)
    └── ai-experiment/
```

### Mise tasks

- `mise run worktree_add <branch> [--base <ref>]` — create a sibling worktree
  at `../executor-worktrees/<sanitized-branch>`. If `<name>` exists locally,
  it's checked out; if it exists on `origin`, it's tracked; otherwise it's
  created from `BASE` (default `main`).
- `mise run worktree_list` — list worktrees attached to this repo.
- `mise run worktree_remove <branch> [--force]` — remove a sibling worktree.
  Refuses if it has uncommitted changes unless `--force`.
- `mise run worktree_prune` — clean stale worktree metadata after a manual
  `rm -rf` of a worktree directory.

Never call `git worktree add`
directly — go through the mise tasks so the location convention and safety
guards stay consistent.

### How Claude should use this

When the user asks you to "work on X in parallel", "spin up a worktree", or
"delegate to another agent on branch Y":

1. From the main checkout, run `mise run worktree_add <branch>`.
2. `cd ../executor-worktrees/<sanitized-branch>` (slashes in the branch name
   become dashes in the directory name; the branch name itself is unchanged).
3. Run `mise install` once if you need the toolchain in the new worktree —
   it is **not** automatic.
4. When the branch is merged or abandoned, run
   `mise run worktree_remove <branch>` from the main checkout.

Slash mapping example: `feature/foo-bar` → directory `feature-foo-bar`,
branch name stays `feature/foo-bar`.

---

## Logging — security/deploy orchestrators must log every step

This is a release-signing tool. When `xcodebuild archive` runs but `codesign`
later fails, the root cause is almost always a quietly-succeeded keychain or
match step. To make those failures attributable from CI output alone, every
public orchestrator under `SecurityKit/`, `DeployKit/`, and any new code
touching keychain / signing / match / notarization **must** log every step.

### Rules

- Each public orchestrator entry point takes both `logger: any LoggerWrapper`
  **and** `verbose: Bool = false`.
- Express each operation as a **small dedicated private function** with a domain
  name (`fetchCertificateFiles`, `resolveKeychainPath`, `unlockTargetKeychain`).
  Do **not** use a generic `runStep("name") { }` wrapper — it hides intent and
  couples logging policy to every operation uniformly.
- Each step function logs one `.debug` line before the call and one after.
  Failures are **always** `.error` and propagate naturally — no do/catch wrapper
  just for re-logging unless the function genuinely handles partial failure.
- Prefix every line with `[component-name]` (e.g. `[match-install]`) so grep
  on CI output isolates one orchestrator's trail.
- The orchestrating method reads as a **sequence of domain verbs** with no
  logging noise inline:

  ```swift
  let files    = try await fetchCertificateFiles(appName: appName, type: type, directory: dir)
  let keychain = try resolveKeychainPath(keychain: keychainName)
  try unlockTargetKeychain(path: keychain, using: password)
  ```

- This applies to new code. If you add a new deploy step, match action, or
  notarization stage, follow this pattern (small named private functions with
  inline logging), not the `runStep`-style helper.

### Reference

- `Sources/SecurityKit/Services/MatchServices/Implementations/MatchServicesDefault.swift` —
  canonical example: `fetchCertificateFiles`, `resolveKeychainPath`,
  `unlockTargetKeychain`, `importP12IfNeeded`, `importCerIfNeeded`.

---

## xcodebuild / docc output — one decorator chain

Every xcodebuild and docc call runs through `CommandRunner.stream(_:output:)` with an
`XcodeBuildOutputFactory.make(settings:formatting:)` output (`Sources/XcodeBuild/CommandShellOutput/`). Never
build `CommandShellDataHandler`s for them by hand.

```
stdout/stderr → LineBufferingHandler (whole lines) ─┬→ RawLogSink      (one log, both streams in order)
                                                    ├→ DiagnosticsCollector (errors, warnings, test failures)
                                                    ├→ QuietFilter → XcbeautifyFormatter → ConsolePrinter
                                                    └→ SummaryPrinter  (at the end)
```

- Each step is an `OutputLineHandler` doing one job; `OutputLinePipeline` serializes both streams, so steps need no
  locks. A new behavior is a new step in the factory, not a flag in an existing step.
- Diagnostics are read from the raw lines (`XcodeBuildDiagnostic.parse`), never from xcbeautify output: xcbeautify
  drops lines and its parser is not public.
- A failed run throws `XcodeBuildFailure` (short, points to the summary and the log), not the stderr dump.
- CLI: `--renderer auto|terminal|github-actions|teamcity|azure-devops`, `--quiet`, `--quieter`, `--log-path`
  (`XcodeBuildOutputOptions`). Colors on terminals and GitLab CI unless `NO_COLOR` is set.
- Tests: unit tests use the logs recorded in `Tests/XcodeBuildTests/Resources/XcodebuildLogs`; user-visible output
  is checked in `Tests/IntegrationTests/XcodeBuildOutputTests.swift`.

---

## Services — expose only the protocol + factory

Service modules in this repo (`SecurityKit`, `DeployKit`, `XcodeBuild`, …)
expose exactly two public surfaces per service:

1. The **protocol** (e.g. `KeychainServices`, `ProvisioningProfileService`).
2. A **`*Factory` enum** with `public static func make(...) -> any <Protocol>`.

The concrete `*Default` struct is **internal**, not `public`. Its `init`,
its methods, and any helper computed properties stay internal too.

### Why

The factory is the seam where dependencies are wired (logger, verbose flag,
env-var fallbacks, default directories). Letting outside callers instantiate
`*Default` directly bypasses that wiring, drifts from the factory's defaults,
and pins consumers to the concrete type. Keeping `*Default` internal forces
every call site to route through `Factory.make(...)`, so future wiring changes
land in exactly one place.

### Pattern (canonical)

```swift
public protocol FooService: Sendable {
    func doThing() throws -> Bar
}

struct FooServiceDefault: FooService {            // ← no `public`
    init(logger: any LoggerWrapper, verbose: Bool) { … }
    func doThing() throws -> Bar { … }
}

public enum FooServiceFactory: Sendable {
    public static func make(
        logger: any LoggerWrapper,
        verbose: Bool = false
    ) -> any FooService {
        FooServiceDefault(logger: logger, verbose: verbose)
    }
}
```

Reference implementations:
- `Sources/SecurityKit/Services/KeychainServices.swift` — `KeychainServices` /
  `KeychainServicesFactory` / `KeychainServicesDefault`.
- `Sources/SecurityKit/Services/ProvisioningProfileService.swift` — same shape.

### Rules

- Tests **inside the same module** can reach `*Default` via
  `@testable import`, but prefer mocking the protocol over instantiating
  the concrete impl.
- Naming stays per the global rule: `<Protocol>Default`, never
  `<Protocol>Impl` / `<Protocol>Implementation`. Visibility and naming
  travel together.
- When you add a new service: write the protocol, the `*Default` (internal),
  and the `*Factory` (public) in the same PR. Don't skip the factory "just
  for now" — that's how `public struct *Default` slips in.

---

**Last Updated**: October 2025
**Version**: 0.10.2
**Primary Developer**: Team at Intech Consulting App
