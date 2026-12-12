# Archive and deployment fixture brief

**Planning only.** Reply with “Use the offline defaults” or edit the fields below. The default plan needs no Apple account, signing material or service credentials. It verifies a real iOS archive and simulates deployment through the service layer. It cannot prove Apple will accept a signed build.

## What to send back

| Question | Proposed answer – edit as needed |
| --- | --- |
| Which project and scheme? | Copy `Fixtures/Xcode/Calculator/Calculator.xcodeproj` with its source directory. Use `CalculatorApp`, iOS, Release, bundle ID `com.executor.fixtures.CalculatorApp`. |
| What should run for real? | CLI version edits and unsigned archive on macOS with full Xcode. Simulate export, credential loading, validation and upload. Disable Sentry. |
| Which version and build should the copy receive? | Marketing version `1.2.3`, build `42`. Use a fresh copy for each run. |
| Where should it run? | Local macOS first. Use the existing opt-in integration suite. No new CI credentials or workflow changes. |
| What failure should we reproduce? | None specified. Add a sanitized command, expected result and short redacted error if you have one. |
| What evidence should we keep? | Commit, Xcode and CLI versions, test totals, archive metadata, simulated call order and redacted failures. Remove temporary artifacts after checks. |
| Any later signed test? | No. If needed, choose signed export only or internal TestFlight and complete the private checklist below. |

Keep secrets out of this file, chat, logs and GitHub. Give only environment variable names or secret manager references. Never attach a private key, password, token JSON, certificate archive or profile.

## Test plan

1. **Check the existing archive.** Reuse `XcodeProjectCommandsTests.archivesTheApp` and the temporary copy helper in `Tests/IntegrationTests/Support/Integration.swift`. The fixture disables signing. Keep AWS variables unset. Check the existing path `Archives/CalculatorApp_iOS.xcarchive/Products/Applications/CalculatorApp.app` and extend coverage to check the app’s bundle ID and version fields after version edits. Verify the source fixture stays unchanged.
2. **Exercise deployment offline.** Extend the injected tools in `Tests/DeployKitTests/DeployCleanupTests.swift`. Record calls from `DeployServiceDefault` and have the fake exporter create a single placeholder IPA in a fresh export directory. Use synthetic credentials and a recording transporter. Keep the tests independent of the archive test and its files. The real `executor deploy run` can upload and has no dry-run option. Do not invoke it in the offline suite.
3. **Prove isolation.** Run each scenario twice with fresh directories. Check for no real signing, keychain mutation, external service calls or leaked synthetic secret values. Remove temporary credentials on success and failure, preserve caller-owned files and delete only test-owned directories.

| Scenario | Expected observation |
| --- | --- |
| Successful deployment simulation | Versions → archive → export → credentials → IPA lookup → validate → upload. The fake transporter receives the same IPA once per operation. |
| Version, archive or export fails | Propagate the failing step. No later operation runs. |
| Missing credentials or missing IPA | Fail before validation and upload. |
| Validation fails | One validation attempt and zero uploads. |
| Upload fails | Surface failure after one attempt. No Sentry publication. |

## Verify from the implementation worktree

Run on macOS with Xcode selected. Confirm the focused integration run actually executes `archivesTheApp` and reports a pass. A skipped or empty run gives no evidence.

```sh
set -e
xcodebuild -version
swift build -c release --product executor
.build/release/executor --version 2>/dev/null || .build/release/executor version
swift test --filter DeployKitTests
swift build --build-tests
export EXECUTOR_BIN="$PWD/.build/release/executor"
EXECUTOR_INTEGRATION_TESTS=1 swift test --skip-build --no-parallel \
  --filter 'XcodeProjectCommandsTests.archivesTheApp'
mise run test-integration
git diff --exit-code -- Fixtures/Xcode/Calculator
```

The factory gate runs the default suite. Attach the opt-in integration results separately.

## Proposed GitHub issue

Copy just the title and body after reviewing the defaults.

**Title** — Test iOS archive metadata and deployment failure handling offline

**Body**

> Extend the Calculator integration tests to verify the unsigned iOS app’s bundle ID and version metadata after changing the build and marketing versions on a temporary copy. Extend DeployKit tests with a simulated IPA export and recording Apple transporter. Verify call order, the exact IPA passed to validation and upload, and early exits for version, archive, export, credentials, missing IPA, validation and upload failures. Assert cleanup and redaction on every path. Preserve the original fixture and caller files. Use no real credentials, signing, external services or uploads. Include focused and full integration results from macOS in the PR and update fixture documentation.

## Factory v2 handoff

The planning branch is `docs/archive-deploy-fixture-plan`. Once approved for filing, create one issue with the `factory` label using the sanitized text above. From the main checkout, request `/factory run <issue-number>`. Factory creates its own `.worktrees/<job-id>` on `factory/<job-id>` from `origin/main`. Include any agreed changes in the issue because local planning files do not follow the job. With `autonomous: false`, expect checkpoints before spec, gate, review, approval and merge. Factory never deploys.

## Private checklist for a separate human-run signed test

Skip this section for offline testing. Keep answers in a private runbook. Planning a signed run does not authorize an upload.

- [ ] Name the operator, isolated macOS runner, Xcode version and intended stop point. Use a dedicated test app and registered bundle ID. Confirm team, entitlements and any extensions.
- [ ] Identify the signing configuration, distribution identity and matching unexpired profiles by reference. Provide the export plist location and verify local export mode. The Calculator fixture disables signing, so prepare a separate signing-enabled copy.
- [ ] Reserve a unique disposable keychain. Match can replace an existing build keychain. Record how to restore the search list and remove only session-owned keys, profiles and generated files.
- [ ] For signed export only, stop after inspecting the signed IPA and entitlements. Avoid `deploy run`.
- [ ] For TestFlight, confirm the App Store Connect test app, unused version/build pair, credential source (`fastlane` or `apple-developer-token`), secret references, authorized operator, internal tester settings and separate explicit upload approval. Verify processing status in App Store Connect. Keep external distribution and release out of scope.
