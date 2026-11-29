# Fixtures

Small projects the integration suite (`Tests/IntegrationTests`, `mise run test-integration`) runs the
real `executor` binary against. Tests copy a fixture to a temporary directory first; never build in place.

| Fixture | Kind | What it covers |
|---|---|---|
| `SPM/Calculator` | Swift package, 2 libraries, XCTest + Swift Testing | `swift build/test`, `xcodebuild build/test spm`, SPM coverage |
| `Xcode/Calculator` | Xcode project (XcodeGen), macOS + iOS framework + unit tests | `xcodebuild build/test xcode` |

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
