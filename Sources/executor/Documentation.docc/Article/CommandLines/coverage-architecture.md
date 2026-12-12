# Coverage architecture

How `executor coverage swift` is wired internally, with step-by-step flow diagrams.

Use `--verbose` to trace artifact discovery, analysis and formatting on stderr. The command appends step names to `app.log` when writable. File paths and tool arguments stay out of diagnostics, and stdout carries the formatted coverage value.

## Overview

The `executor coverage swift` subcommand reports a single coverage percentage for a Swift Package Manager project. It supports three backends, chosen with `--type`:

| `--type`    | Source artefact                                 | Implementation                                                 |
|-------------|-------------------------------------------------|----------------------------------------------------------------|
| `codecov`   | `.build/debug/codecov/*.json`                   | ``CodeCoverageCodecov`` (parses JSON directly)                 |
| `llvm-cov`  | `*PackageTests.xctest` + `default.profdata`     | ``CodeCoverageLLVMCov`` (shells out to `xcrun llvm-cov export`)|
| `xcode`     | `**/Logs/Test*/*.xcresult`                      | ``CodeCoverageXcode`` (shells out to `xcrun xccov`)            |

All three conform to the same protocol — `CodeCoverageService` — and return a single rounded `Double`.

The article walks through the layers, then drills into each backend's flow as a sequence diagram. Read the **Extension points** section at the bottom before adding a new feature.

## High-level architecture

```mermaid
flowchart LR
    CLI[executor coverage swift]
    Opts[SwiftCodeCoverageOptions]
    Factory[CodeCoverageFactory.run]
    LLVM[CodeCoverageLLVMCov]
    Cov[CodeCoverageCodecov]
    XC[CodeCoverageXcode]
    Runner[CommandRunnerService]
    Out[CodeCoverageOutputFormat]

    CLI --> Opts --> Factory
    Factory -->|--type llvm-cov| LLVM
    Factory -->|--type codecov| Cov
    Factory -->|--type xcode| XC
    LLVM --> Runner
    XC --> Runner
    LLVM --> Out
    Cov --> Out
    XC --> Out
```

Key files:

- CLI: `Sources/executor/CodeCoverage/CodeCoverage.swift`
- Factory: `Sources/CodeCoverage/CodeCoverageFactory.swift`
- Service protocol: `Sources/CodeCoverage/CodeCoverageService/CodeCoverageService.swift`
- Services: `Sources/CodeCoverage/CodeCoverageService/Implementations/`
- Shell runner: `Sources/CodeCoverage/CommandRunnerService/`
- Output formatter: `CodeCoverageOutputFormatDefault` in `CodeCoverageService.swift`

The CLI does no real work itself: it parses arguments and hands them to the factory. The factory does the artefact lookup (globbing for `*.profdata`, `*.xcresult`, `codecov/*.json`) and constructs the right service. Each service computes one rounded percentage and prints it via the output formatter.

## Mode 1 — Codecov (default)

The fastest path: the JSON produced by `swift test --enable-code-coverage --show-codecov-path` is parsed directly. No external tool invocation.

```mermaid
sequenceDiagram
    participant CLI as SwiftCodeCoverage.run()
    participant F as CodeCoverageFactory.runCodecov
    participant S as CodeCoverageCodecov
    participant FS as FileSystem
    participant Calc as CoverageCalculatorDefault
    participant Out as CodeCoverageOutputFormatDefault

    CLI->>F: currentDirectory, ignoreFilenameRegex, derivedData
    F->>FS: glob "debug/codecov/*.json"
    FS-->>F: codecov json path
    F->>S: init(codecovJsonPath, regex, calculator)
    CLI->>S: run()
    S->>FS: read JSON
    FS-->>S: bytes
    S->>S: decode SPMCoverage
    S->>S: filteringFiles(excludedFromSearchWithPattern:)
    S->>Calc: calculate(files:)
    Calc-->>S: weighted Double
    S->>S: roundToDecimal()
    S-->>F: percentage
    F->>Out: format(percentage)
    Out-->>CLI: stdout "Test Coverage: 35.75%"
```

**Calculation** (in `CoverageCalculatorDefault`):

```
totalLines      = Σ file.summary.count
coverageValue   = Σ (file.summary.percent × file.summary.count) / totalLines
result          = coverageValue.roundToDecimal()       // 2 decimals
```

Empty file list returns 0.0 (the `reduce` never iterates — no divide-by-zero).

## Mode 2 — LLVM-cov (SPM via `xcrun llvm-cov`)

Used when you want the raw LLVM totals (no per-file weighted average). The service trusts the report's `totals.lines.percent` and just rounds it.

```mermaid
sequenceDiagram
    participant CLI as SwiftCodeCoverage.run()
    participant F as CodeCoverageFactory.runLlvmCov
    participant S as CodeCoverageLLVMCov
    participant FS as FileSystem
    participant R as CommandRunnerService
    participant Sh as xcrun llvm-cov export
    participant Out as CodeCoverageOutputFormatDefault

    CLI->>F: currentDirectory, ignoreFilenameRegex, derivedData
    F->>FS: glob "debug/**/*PackageTests"
    FS-->>F: xctest binary
    F->>FS: glob "debug/**/*.profdata"
    FS-->>F: profdata file
    F->>S: init(executorPackageTests, instrProfile, regex, commandRunnerService)
    CLI->>S: run()
    S->>R: export(executorPackageTests, instrProfile, ignoreFilenameRegex)
    R->>Sh: xcrun llvm-cov export <binary> -instr-profile=<profdata> -ignore-filename-regex=<regex>
    Sh-->>R: JSON on stdout
    R-->>S: SwiftCoverageReport
    S->>S: data.first?.totals.lines.percent
    S->>S: roundToDecimal()
    S-->>F: percentage
    F->>Out: format(percentage)
```

If `data` is empty (no test ran), the service returns 0.0.

The shell-out is encapsulated behind `CommandRunnerService.export(executorPackageTests:instrProfile:ignoreFilenameRegex:)` — the service itself takes a protocol, which is what makes unit-testing trivial (see `Tests/CodeCoverageTests/CodeCoverageLLVMCovTests.swift`).

## Mode 3 — Xcode (`xcresult`)

For Xcode-driven test runs (`xcodebuild test`) that produce an `.xcresult` bundle.

```mermaid
sequenceDiagram
    participant CLI as SwiftCodeCoverage.run()
    participant F as CodeCoverageFactory.runXcode
    participant S as CodeCoverageXcode
    participant FS as FileSystem
    participant R as CommandRunnerService
    participant Sh as xcrun xccov view --report --json
    participant Out as CodeCoverageOutputFormatDefault

    CLI->>F: currentDirectory, ignoreFilenameRegex, derivedData
    F->>FS: glob "**/Logs/Test*/*.xcresult"
    FS-->>F: xcresult bundle
    F->>S: init(xcresultFile, commandRunnerService, ignoreFilenameRegex)
    CLI->>S: run()
    S->>R: xccov(xcresultFile)
    R->>Sh: xcrun xccov view --report --json <xcresult>
    Sh-->>R: JSON on stdout
    R-->>S: XcodeBuildCoverage
    S->>S: filteringTargets(excludedTargets:) + filteringFiles(pattern:)
    S->>S: weighted lineCoverage across targets
    S->>S: roundToDecimal()
    S-->>F: percentage
    F->>Out: format(percentage)
```

## Data models

```mermaid
classDiagram
    class SPMCoverage {
        +[SPMCoverageData] data
        +filteringFiles(notOn) SPMCoverage
        +filteringFiles(excludedFromSearchWithPattern) SPMCoverage
    }
    class SPMCoverageData {
        +[SPMCoverageFile] files
    }
    class SPMCoverageFile {
        +String filename
        +SPMCoverageSummary summary
    }
    class SPMCoverageSummary {
        +Int count
        +Int covered
        +Float percent
    }
    class SwiftCoverageReport {
        +[Datum] data
        +String type
        +String version
    }
    class XcodeBuildCoverage {
        +Int coveredLines
        +Int executableLines
        +Float lineCoverage
        +[Target] targets
    }

    SPMCoverage --> SPMCoverageData
    SPMCoverageData --> SPMCoverageFile
    SPMCoverageFile --> SPMCoverageSummary
```

- `SPMCoverage` is the **input** shape for the Codecov flow (parsed from `codecov/*.json`).
- `SwiftCoverageReport` is the **input** shape for the LLVM-cov flow (parsed from `xcrun llvm-cov export` stdout).
- `XcodeBuildCoverage` is the **input** shape for the Xcode flow (parsed from `xcrun xccov view` stdout).

All three converge on a single `Double` percentage out of `CodeCoverageService.run()`.

## Shared contracts

### Rounding — `Double.roundToDecimal(_:)`

Defined at `Sources/CodeCoverage/Double+Extensions.swift`. Every service rounds its final percentage through this helper before printing. Default is 2 fraction digits. Uses platform `round()` (away-from-zero at `.5`), so `76.555 → 76.56` and `-76.555 → -76.56`.

If you need a different precision (e.g. integer-only output), do **not** override it locally — extend the formatter (``CodeCoverageOutputFormat``) so all backends stay consistent.

### Filename filtering — `String.isExcludedFromSearch(pattern:)`

Defined at `Sources/CodeCoverage/String+Extensions.swift`:

```swift
extension String {
    func isExcludedFromSearch(pattern: String) -> Bool {
        range(of: pattern, options: .regularExpression) == nil
    }
}
```

> Naming caveat: the helper returns **true when the regex does *not* match** the string. Consequently, `SPMCoverageData.filteringFiles(excludedFromSearchWithPattern:)` **keeps** files whose names don't match the regex. The default regex from `CodeCoverage.Constants.ignoreFilenameRegex` is `\.build|Tests`, so `.build/...` and `Tests...` filenames are dropped — which is what callers want.
>
> The name is misleading but the behaviour is correct; do not "fix" it without coordinating with all three backends.

### Output format

`CodeCoverageOutputFormatDefault` wraps `String(format:)` with the configurable `--output-formatter` argument (default `"Test Coverage: %.2f%%"`) and prints to stdout. The format string takes one `Double` (the rounded percentage).

## Where the artefacts come from

Before any of the three services can produce a percentage, `swift test --enable-code-coverage` (or `xcodebuild test -enableCodeCoverage YES`) must have run **first**. The factory's glob lookups only succeed against artefacts produced by an earlier test step.

```mermaid
flowchart TD
    A[swift test --enable-code-coverage]
    A --> B1[.build/debug/codecov/*.json]
    A --> B2[.build/debug/**/*.profdata]
    A --> B3[.build/debug/**/*PackageTests]
    C[xcodebuild test -enableCodeCoverage YES]
    C --> D[**/Logs/Test*/*.xcresult]

    B1 -->|codecov| CC[CodeCoverageCodecov]
    B2 -->|llvm-cov| LL[CodeCoverageLLVMCov]
    B3 -->|llvm-cov| LL
    D -->|xcode| XX[CodeCoverageXcode]
```

The factory throws if an expected artefact is missing:

- `CodeCoverageError.notFoundXCTest` — `*PackageTests` binary not found (LLVM-cov / Xcode).
- `CodeCoverageError.notFoundProfData` — `*.profdata` not found (LLVM-cov).
- `CodeCoverageError.notFoundCodeCovJson` — `codecov/*.json` not found (Codecov).

## Extension points

Where to plug in when adding new coverage features:

### Add a new backend (e.g. Slather, Coverlet)

1. Add a case to `CodeCoverageFactory.CodeCoverageSwiftType`.
2. Add a `runMyBackend(...)` static helper in `CodeCoverageFactory` — handle the artefact lookup there.
3. Add a new service type `Sources/CodeCoverage/CodeCoverageService/Implementations/CodeCoverageMyBackend.swift` conforming to `CodeCoverageService`.
4. Inject `CommandRunnerService` (or a more specific shell wrapper) via the initializer so the unit test can mock it.
5. Mirror `Tests/CodeCoverageTests/CodeCoverageLLVMCovTests.swift` — hand-build the response model, mock the runner, assert `run()` returns the expected rounded `Double`.

### Add a new shell command (e.g. `xcrun xccov view --files-changed`)

1. Extend the `CommandRunnerService` protocol in `Sources/CodeCoverage/CommandRunnerService/CommandRunnerService.swift`.
2. Implement it in `CommandRunnerServiceXcrun` (`.../Implementations/CommandRunnerServiceDefault.swift`).
3. Add the method to `CommandRunnerServiceMock` in `Tests/CodeCoverageTests/Mocks/CommandRunnerServiceMock.swift` so existing tests still compile.

### Add per-file output, deltas, or thresholds

These don't need a new backend — they belong in a new ``CodeCoverageOutputFormat`` implementation. The protocol takes a `Double`; if you need richer data (per-file lines), widen the protocol and have each service emit its native model alongside the percentage, then have the formatter render it.

### Add a new model field

If you only need to read a new field from an existing tool's JSON, add it as an optional `let` on the relevant model (`SPMCoverage*`, `SwiftCoverageReport.Datum.*`, `XcodeBuildCoverage.*`). JSON decoders ignore unknown keys but require declared keys to be present — making the new property optional keeps backwards-compatibility with older outputs.

## Test seams

Every service is constructed by injection — no globals, no `static` configuration. That means each backend is unit-testable in isolation:

- ``CodeCoverageCodecov`` takes a `CoverageCalculator` (replace with a stub to assert the percentage flows back unchanged).
- ``CodeCoverageLLVMCov`` and ``CodeCoverageXcode`` take a `CommandRunnerService` (replace with `CommandRunnerServiceMock` to feed canned `SwiftCoverageReport` / `XcodeBuildCoverage` values).
- `CoverageCalculatorDefault` is a pure function — test directly.
- `Double.roundToDecimal(_:)` is a pure function — test directly.

See `Tests/CodeCoverageTests/` for working examples of each pattern.
