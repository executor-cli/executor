# Fixtures

Small projects the integration suite (`Tests/IntegrationTests`, `mise run test-integration`) runs the
real `executor` binary against. Tests copy a fixture to a temporary directory first; never build in place.

| Fixture | Kind | What it covers |
|---|---|---|
| `SPM/Calculator` | Swift package: 2 libraries, `calc` executable, DocC catalog, XCTest + Swift Testing | `swift build/test/export`, `coverage swift`, `test report`, `dgraph`, `xcodebuild build/test/docc/docc-multiplatform spm` |
| `Xcode/Calculator` | Xcode project (XcodeGen): iOS + macOS SwiftUI app, framework with DocC, unit tests, apple-generic versioning | `xcodebuild build/test/scheme/destination/docc/archive/export-xctrunner xcode`, `test report`, `deploy version` |

The suite runs every command with `--help` and checks Sentry behavior with a missing or failing CLI.
Security integration tests move to match-cli (#21).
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

Integration tests run without remote dependencies or code signing. For fixed coverage, `multiply` and `reset` stay
untested on purpose — changing fixture code means updating expected coverage in the same commit.

The Xcode project is generated: edit `project.yml`, then `mise run fixtures_generate`.

## Notarize a standalone CLI

Use the [NotaryCLI fixture](SPM/NotaryCLI) to build a universal SwiftPM executable and check its signed, stapled installer without installing it. Run `mise run notary-cli:smoke` for the unsigned release test.

## Deploy Calculator to TestFlight

On macOS with Xcode, run `mise run build` at the repository root, then
`cd Fixtures/Xcode/Calculator` and run `mise install`. Configure a local `.env` using
`.env.dist` as a template. Supply the S3 and signing credentials for match. If
`FASTLANE_API_TOKEN_JSON` is empty, the task reads the API key from `fastlane-copy.json`
in this directory. Keep both credential files private.

The API key needs access to an App Store Connect app record for
`fr.intech-consulting.calculator`. Match needs the distribution certificates, private keys
and an App Store provisioning profile for each selected platform.

Choose one command. Each performs a real upload. Replace `1` with an unused build number
and `1.0.0` with the marketing version.

| Target | Command |
|---|---|
| iOS | `mise run deploy:ios 1 1.0.0` |
| macOS | `mise run deploy:macos 1 1.0.0` |
| iOS then macOS | `mise run deploy 1 1.0.0` |

Each platform deployment generates a fresh password for its temporary keychain.
Leave `KEY_PASSWORD` empty for these tasks. For standalone `mise run match` and
`mise run deploy:run`, supply the same `KEYCHAIN_PASSWORD` or `KEY_PASSWORD` to both.
`P12_PASSWORD` is the separate password for the signing certificate.

Each run stages a signed project and keeps archives, exports and logs under the ignored
`.deploy/` directory. Executor removes its temporary API key and the task deletes its
dedicated keychain and restores provisioning profiles on exit. The local credential files remain in place.

## Distribute Calculator from the repository root

Use the Calculator setup above. Choose the destination before running a task. All three commands contact Apple.

| Command | Destination | Signing assets |
|---|---|---|
| `mise run calculator:deploy:ios 2 1.0.0` | iOS TestFlight | Apple Distribution and the iOS App Store profile |
| `mise run calculator:deploy:macos 2 1.0.0` | macOS TestFlight | Apple Distribution, Mac Installer Distribution and the macOS App Store profile configured in `deploy.yml` |
| `mise run calculator:notarize 2 1.0.0` | Notarized macOS app ZIP for direct distribution | Developer ID Application identity with its private key and the matching Developer ID profile |

For direct distribution, put the macOS signing assets in the match `Notary` collection.
The Developer ID provisioning profile must be named
`AppStore fr.intech-consulting.calculator.notarize` and match the Calculator bundle ID
and team. The API key must be able to submit to Apple's notary service. Inside the
fixture directory the equivalent command is `mise run notarize 2 1.0.0`. The original
`calculator:pkg` and `pkg` task names still produce the same app ZIP.

The task generates a hardened Release project from `notary.yml` and runs
`executor deploy notarize xcode` with `exports-option/macos/notarize.plist`.
Executor archives and exports the release, waits for Apple to accept it, staples the
ticket to the app and creates a versioned ZIP in `Fixtures/Xcode/Calculator/.deploy/macOS.*/`.
The signed export stays in that directory's `exports/` folder.

The Calculator deployment sets `ITSAppUsesNonExemptEncryption` to false for the current
local arithmetic app. Reassess the declaration if the app or its dependencies change.
