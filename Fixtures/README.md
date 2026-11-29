# Fixtures

Small projects the integration suite (`Tests/IntegrationTests`, `mise run test-integration`) runs the
real `executor` binary against. Tests copy a fixture to a temporary directory first; never build in place.

| Fixture | Kind | What it covers |
|---|---|---|
| `SPM/Calculator` | Swift package: 2 libraries, `calc` executable, DocC catalog, XCTest + Swift Testing | `swift build/test/export`, `coverage swift`, `test report`, `dgraph`, `xcodebuild build/test/docc/docc-multiplatform spm` |
| `Xcode/Calculator` | Xcode project (XcodeGen): iOS + macOS SwiftUI app, framework with DocC, unit tests, apple-generic versioning | `xcodebuild build/test/scheme/destination/docc/archive/export-xctrunner xcode`, `test report`, `deploy version` |

Every command is also run with `--help` (the whole tree is walked). The `security` commands are tested in match-cli, where they move (#21). Commands that need real
credentials (notarization, Sentry, App Store Connect) are only covered by the `--help` walk.
Known bugs are wrapped in `withKnownIssue("#<issue>: …")`: they do not block a release, and the test
fails once the bug is fixed so the marker gets removed.

Failure modes are switched on with compilation conditions instead of extra fixtures:

| Condition | Effect |
|---|---|
| `FIXTURE_FAIL` | adds one failing XCTest and one failing Swift Testing test |
| `FIXTURE_BUILD_ERROR` | adds a type error |
| `FIXTURE_WARNING` | adds a `#warning` |

SPM: `swift test -Xswiftc -DFIXTURE_FAIL`. xcodebuild (project or package): pass the build setting
`'OTHER_SWIFT_FLAGS=$(inherited) -DFIXTURE_FAIL'`.

Rules: no remote dependencies, no code signing. Code with fixed coverage: `multiply` and `reset` stay
untested on purpose — changing fixture code means updating expected coverage in the same commit.

The Xcode project is generated: edit `project.yml`, then `mise run fixtures_generate`.
