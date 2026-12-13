# iOS deployment and signing review

Updated for the working tree on `fix/fix-deployment`. Full match installation requires a dedicated keychain name. **Any existing build keychain with that name is deleted permanently after asset validation.** Reserve the name for this job. Login and the current default are protected.

[Lifecycle](#lifecycle) · [Command trace](#command-trace) · [Ranked defects](#ranked-defects) ·
[Makefile changes](#makefile-changes) · [Implementation order](#implementation-order) ·
[Acceptance tests](#acceptance-tests)

## Lifecycle

| Step | Status | Evidence in the reviewed working tree |
|---|---|---|
| 1. Fetch signing assets | DONE | [MatchSourceRemoteStorage.swift:34–74](../Sources/SecurityKit/Services/MatchSource/Implementations/MatchSourceRemoteStorage.swift#L34) selects certificates and profiles from one listing. Full installs reject missing certificates, P12 or profiles before downloading. |
| 2. Decrypt and validate | DONE | [MatchOrchestratorDefault.swift:60–85](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L60) stages and validates before keychain mutation. [SigningCompatibility.swift:13–48](../Sources/SecurityKit/UseCases/SigningCompatibility.swift#L13) checks expiry, bundle ID, team and certificate authorization. |
| 3. Create dedicated keychain | DONE | [MatchOrchestratorDefault.swift](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L242) checks the destination, removes an existing build keychain and creates a new one. It leaves the user default unchanged. |
| 4. Import signing identity | DONE | [MatchServicesDefault.swift:137–212](../Sources/SecurityKit/Services/MatchServices/Implementations/MatchServicesDefault.swift#L137) imports the staged files and sets partitions. [MatchOrchestratorDefault.swift:188–196](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L188) checks valid code-signing identities before installing profiles. |
| 5. Install provisioning profiles | DONE | [MatchOrchestratorDefault.swift:63–65](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L63) snapshots profiles before keychain changes. [ProfileStore.swift:68](../Sources/SecurityKit/Services/MatchServices/Implementations/ProfileStore.swift#L68) installs by UUID, reuses identical files and journals changes for recovery. |
| 6. Register keychain | DONE | [BuildKeychain.swift](../Sources/SecurityKit/Services/KeychainServices/BuildKeychain.swift) prepends the new keychain once after profile installation and verifies the ordered list. |
| 7. Build and archive | DONE | [DeployServiceDefault.swift:18–38](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L18) sets versions and calls [XcodeBuildServicesArchive.swift:13–46](../Sources/XcodeBuild/XcodeBuildServices/XcodeBuildServicesArchive.swift#L13). |
| 8. Export application | DONE | [DeployServiceDefault.swift:40–44](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L40) calls [XcodeBuildServicesExportArchive.swift:13–38](../Sources/XcodeBuild/XcodeBuildServices/XcodeBuildServicesExportArchive.swift#L13) with the archive path, export path and plist. |
| 9. Remove session assets | PARTIAL | [KeychainServicesDefault.swift:103–135](../Sources/SecurityKit/Services/KeychainServices/Implementations/KeychainServicesDefault.swift#L103) deletes the keychain. [DeployServiceDefault.swift:46–52](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L46) registers credential cleanup late. Staging is cleaned during install, but installed profiles remain. |
| 10. Restore original search list | PARTIAL | Failed installs restore unrelated paths. Deploy restores its own changes. Cross-process recovery after interruption still needs a persisted snapshot. |

**Verification scope.** DONE means the command is wired. The unit suite covers validation and mocked keychain operations. A macOS CLI test
uses a loopback S3 fixture and an expired CMS profile. It verifies the rejection leaves
the original default and search list unchanged. A live Apple distribution identity,
production S3, signed archive and upload have not been tested.

## Command trace

1. **Install.** [MatchInstallRemoteStorage.swift:46–95](../Sources/executor/Security/SubCommands/Match/MatchInstall/MatchInstallRemoteStorage.swift#L46) builds the remote source, keychain service,
   OpenSSL service and match orchestrator. [MatchOrchestratorDefault.swift:57–90](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L57) checks staged certificates
   and profiles before keychain creation. After import it checks the expected identity
   under the signing policy, installs the profiles, prints the report and removes staging.
2. **Copy credentials.** The Makefile copies the token to `fastlane.json` in the working
   directory. [AppleAPITokenOperationDefault.swift:57–72](../Sources/DeployKit/AppleAPITokenOperation/Implementations/AppleAPITokenOperationDefault.swift#L57) prefers that file over
   `FASTLANE_API_TOKEN_JSON`. Deployment reads it only after export.
3. **Deploy.** [DeploySubCommand.swift:175–235](../Sources/executor/Deploy/SubCommands/DeploySubCommand.swift#L175) builds the operations and parameters through
   [DeployKitFactory.swift:15–46](../Sources/DeployKit/DeployKitFactory.swift#L15) and calls `deploy(options:)`. [DeployServiceDefault.swift:15–110](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L15)
   updates versions, archives, exports, loads credentials, finds an IPA, validates and
   uploads it, then optionally runs Sentry operations.
4. **Delete.** [Keychain.swift:132–161](../Sources/executor/Security/SubCommands/Keychain.swift#L132) delegates to [KeychainServicesDefault.swift:103–135](../Sources/SecurityKit/Services/KeychainServices/Implementations/KeychainServicesDefault.swift#L103).
   Deletion protects login and the current default. It leaves the other search-list entries alone.

## Ranked defects

| Priority | Findings |
|---|---|
| P0 — user state and data loss | [1. Restore state](#1-restore-state) · [2. Parse paths](#2-parse-paths) · [3. Protect existing keychains](#3-protect-existing-keychains) |
| P1 — signing and cleanup | [4. Wire deploy options](#4-wire-deploy-options) · [5. Stage before mutation](#5-stage-before-mutation) · [6. Verify identities](#6-verify-identities) · [7. Set partitions once](#7-set-partitions-once) · [8. Track profiles](#8-track-profiles) · [9. Clean credentials](#9-clean-credentials) |
| P2 — conditional failures | [10. Scope S3 selection](#10-scope-s3-selection) · [11. Tighten deployment checks](#11-tighten-deployment-checks) |

### 1. Restore state

**Partially implemented.** Generic deletion no longer resets the user list to login. Failed installation attempts roll back the newly created keychain and profiles. A previous build keychain deleted during replacement cannot be recovered.

Local tool help distinguishes two independent settings.

| Command | Effect |
|---|---|
| `security list-keychains -d user -s <paths...>` | Replaces the ordered user search list. |
| `security default-keychain -d user -s <path>` | Changes the user default keychain. |

**Remaining work.** Persist the original ordered paths
and default **before creation**, since an installation-time snapshot is needed by a
different process. Use a private, atomically updated manifest containing the session ID,
keychain path, creation status, original state, staging root and profile changes.
Keep passwords out of it. Validate ownership and allowed paths before cleanup.

Use the existing setter at [KeychainServicesDefault.swift:420–437](../Sources/SecurityKit/Services/KeychainServices/Implementations/KeychainServicesDefault.swift#L420) for both operations.

```swift
let updated = [target] + original.filter { $0 != target }
try await keychainService.setSearchList(updated, domain: .user)
// During cleanup, after attempting removal of owned assets
try await keychainService.setSearchList(original, domain: .user)
```

Avoid changing the default. If a session did change it, restore the saved absolute path.
Attempt restoration even if an earlier cleanup action fails. Keep the manifest on failure
for a retry. Serialize signing sessions sharing a macOS user so snapshots cannot overlap.

**Test.** Start with three ordered paths and a custom default. Verify exact equality after
success, archive failure and a simulated deletion error. Repeat cleanup to prove idempotence.

### 2. Parse paths

**Implemented.** [BuildKeychain.swift](../Sources/SecurityKit/Services/KeychainServices/BuildKeychain.swift) parses quoted absolute paths, preserves spaces and rejects malformed entries. Registration uses one `-s` and verifies the resulting order.

### 3. Protect existing keychains

**Implemented.** Full installation requires an explicit stem such as `executor-release`. Use a unique stem for parallel builds. The requested build keychain is disposable. Validation rejects login, paths, extensions, symbolic links, hard links and the active default. Failure to delete stops creation. Failed creation never triggers another delete.

### 4. Wire deploy options

**Implemented.** Both `deploy run` and `xcodebuild archive` accept the same keychain name through [SigningKeychainOptions.swift](../Sources/executor/Security/SigningKeychainOptions.swift). Pass the stem from Make, for example `--keychain executor-release`. [SecurityKit](../Sources/SecurityKit/Services/KeychainServices/Implementations/KeychainServicesDefault.swift#L269) resolves it under the configured keychains directory and adds the `.keychain-db` extension. Both commands unlock that keychain and verify a valid signing identity. [XcodeBuildRunnerConfigurator.swift](../Sources/XcodeBuild/XcodeBuildRunnerConfigurator/XcodeBuildRunnerConfigurator.swift#L260) passes the absolute path via `OTHER_CODE_SIGN_FLAGS=$(inherited) --keychain "<path>"`. For archive, the configurator discards direct passthrough assignments to `OTHER_CODE_SIGN_FLAGS`. With no named keychain it emits no assignment. Otherwise it emits one when building the command. Project and xcconfig settings can still apply. [ArchiveSigningTests.swift](../Tests/XcodeBuildTests/ConfiguratorTests/ArchiveSigningTests.swift) covers conflicting arguments, repeated builds and reset.

The Calculator fixture confirmed the setting with `xcodebuild -showBuildSettings`. Export uses the user search list and export options. For manual export, select the distribution certificate by SHA-1 in the plist if multiple identities could match. Actual distribution signing remains unverified.

### 5. Stage before mutation

**Implemented.** [MatchOrchestratorDefault.swift:60–85](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L60) fetches each asset set once into a private directory.
[OpenSSLCommand.swift:11–45](../Sources/SecurityKit/Services/OpenSSL/OpenSSLCommand.swift#L11) checks certificate dates and compares the P12 private
key's public key with the leaf certificate. The private key stays in memory during inspection.
[ProvisioningProfileService.swift:47–50](../Sources/SecurityKit/Services/ProvisioningProfileService.swift#L47) strictly decodes each profile before keychain setup.
Normal installs attempt staging cleanup on success and failure. Dry-run retains its files.
An import failure triggers rollback of the new keychain and the search list.

### 6. Verify identities

**Implemented.** [SigningCompatibility.swift:13–48](../Sources/SecurityKit/UseCases/SigningCompatibility.swift#L13) requires a future expiry and matches
the requested bundle and team. Supply `--team-id` to pin the expected Apple team.
When omitted, App Store profiles must contain a team ID and agree with each other.
The iOS App Store check rejects device lists, enterprise coverage and debugging.
Each profile must authorize a staged signing certificate.

After import, [KeychainServicesDefault.swift:495–515](../Sources/SecurityKit/Services/KeychainServices/Implementations/KeychainServicesDefault.swift#L495) uses `find-identity -p codesigning` for signing checks.
The parser needs both headers, so this query omits `-v`. The basic policy remains available
for the diagnostic report. Only valid identities matching staged certificates can authorize
profile installation. The existing destination stays intact if that check fails.

See [compatibility tests](../Tests/SecurityKitTests/SigningCompatibilityTests.swift),
[install order tests](../Tests/SecurityKitTests/MatchInstallValidationTests.swift) and
[CLI tests](../Tests/IntegrationTests/SecurityCommandsTests.swift).

### 7. Set partitions once

**Implemented for named keychains.** [MatchServicesDefault.swift:203–212](../Sources/SecurityKit/Services/MatchServices/Implementations/MatchServicesDefault.swift#L203) applies the existing Apple tools
partition list once after P12 import. Noninteractive signing on the deployment runner
still needs a smoke test with its real identity.

### 8. Track profiles

**Implemented for installation.** [ProfileInstallation](../Sources/SecurityKit/Services/MatchServices/Implementations/ProfileStore.swift#L6) rejects malformed UUIDs, unsupported extensions and conflicting content for one destination. It keeps both supported profile extensions and normalizes UUIDs to uppercase.
The installer writes a private recovery journal next to the Xcode profiles directory before changing files. The full install report prints its path.

| Destination | Install | Cleanup |
|---|---|---|
| Missing | Record creation and install atomically. | Remove the session copy. |
| Identical | Reuse unchanged. | Leave untouched. |
| Different | Back up and journal before replacement. | Restore original bytes. |

A failed batch rolls back its completed writes. [ProfileInstallationTests](../Tests/SecurityKitTests/ProfileInstallationTests.swift) covers all three cases, conflicting files and changes made after installation.

**Step 9 remains open.** Save the report’s installation ID in the deployment session and call `MatchServices.restoreProfiles(installationID:)` during cleanup. Restoration checks current bytes and retains the journal on conflict. Keychain deletion currently leaves profiles and journals in place. Avoid the global delete-profiles command for session cleanup. Profile discovery by the runner’s Xcode remains unverified.

### 9. Clean credentials

**P1.** [DeployServiceDefault.swift:34–52](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L34) registers cleanup after export and suppresses cleanup errors.
[AppleAPITokenOperationDefault.swift:18–55](../Sources/DeployKit/AppleAPITokenOperation/Implementations/AppleAPITokenOperationDefault.swift#L18) ignores the P8 creation result and reloads JSON to
decide which key to delete.

**Fix.** Prefer the existing JSON environment fallback
in a working directory without `fastlane.json`. Create the P8 exclusively with restrictive
permissions, check the write and track the exact owned path. Pass its directory through
the existing `API_PRIVATE_KEYS_DIR` wiring at [ITuneTransporterDefault.swift:23–33](../Sources/DeployKit/ITuneTransporter/Implementations/ITuneTransporterDefault.swift#L23) and lines 48–60.
Report cleanup errors and preserve pre-existing files.

**Test.** Simulate partial download, archive, export, key creation and upload failures.
Check that session secrets disappear and pre-existing JSON and P8 files remain identical.

### 10. Scope S3 selection

**Implemented for the optimized layout.** [MatchRegex.swift:71–100](../Sources/SecurityKit/Services/MatchRegex/MatchRegex.swift#L71)
matches the bundle ID literally and scopes certificates and profiles to the supplied
`--team-id` path component. Specify the team for a shared bucket. Without it, the
fetch can include several teams and profile validation checks consistency later.

```text
<team>/certs/AppStore/{distribution,apple_worldwide_distributor}.{cer,p12}
<team>/AppStore/<bundle-id>/<filename>.mobileprovision
```

[Remote downloads](../Sources/SecurityKit/Services/MatchSource/Implementations/MatchSourceRemoteStorage.swift#L176)
use exact object keys. A full install downloads the complete selection before decryption.
A dry-run shares a listing across the two reports and permits empty matches.
[CLI tests](../Tests/IntegrationTests/SecurityCommandsTests.swift#L45) count requests
against a loopback S3 fixture and verify that incomplete installs issue no object GETs.

**Dependency.** [Package.resolved:311–317](../Package.resolved#L311) pins remote storage
1.0.1. In that checkout, `RemoteFilesStorageAWSS3.swift:169–189` advances pagination
using `output.continuationToken`. Use `output.nextContinuationToken` upstream, then pin
the corrected release. [AWS ListObjectsV2](https://docs.aws.amazon.com/AmazonS3/latest/API/API_ListObjectsV2.html)
defines the next-page field. Whether this bucket requires pagination is unverified.

**Remaining upstream test.** Check that a two-page response advances exactly once.

### 11. Tighten deployment checks

**P2.** These independent issues affect repeatability and troubleshooting.

| Location and cause | Fix | Test |
|---|---|---|
| Build keychain settings use `-l -u -t 3600`. | Re-unlock at deployment. | Check effective settings with `security show-keychain-info`. |
| [MatchKeychainArguments.swift:14–22](../Sources/executor/Security/SubCommands/Match/MatchKeychainArguments.swift#L14) advertises a fallback omitted by [MatchOrchestratorDefault.swift:210–219](../Sources/SecurityKit/Orchestrators/OrchestratorMatch/Implementations/MatchOrchestratorDefault.swift#L210). | Resolve flag, then `KEYCHAIN_PASSWORD`, then `KEY_PASSWORD` consistently. | Test precedence and missing values. |
| [DeploySubCommand.swift:230–235](../Sources/executor/Deploy/SubCommands/DeploySubCommand.swift#L230) creates an unused logger. [DeployServiceDefault.swift:54–66](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L54) prints directly. | Inject the logger and use the repository's step logging rules. | Assert step order and absence of secrets. |
| [DeployKitFactory.swift:30–43](../Sources/DeployKit/DeployKitFactory.swift#L30) reuses scheme/platform paths. [DeployServiceDefault.swift:59–70](../Sources/DeployKit/DeployService/Implementations/DeployServiceDefault.swift#L59) chooses the first file. | Give each run a distinct export root and require exactly one expected IPA. | Test stale, missing and multiple IPA files. |

## Makefile changes

**Safe preparation with the current CLI.** Use a unique keychain stem, private staging
directory and per-run output roots. Export `KEYCHAIN_PASSWORD`, `P12_PASSWORD`,
`ENCRYPTION_SECRET` and the required AWS configuration. Avoid a working-directory token
copy when using the JSON environment fallback. Use this pattern inside one Make recipe shell, with the signing passwords exported in the environment. Arm cleanup only after installation succeeds. Keep the existing credential setup between install and deploy.

```makefile
deploy:
	@set -eu; \
	keychain="executor-release"; \
	executor security match install remote-storage "$(APP)" --type AppStore --platform iOS --keychain "$$keychain" --verbose; \
	trap 'status=$$?; executor security keychain delete "$$keychain" --verbose || true; exit "$$status"' EXIT; \
	executor deploy run "$(BUILD)" "$(VERSION)" --scheme "$(SCHEME)" --platform iOS --export-options-plist "$(EXPORT_OPTIONS_PLIST)" --keychain "$$keychain" --verbose
```

**Proposed interface after the Swift fixes.** Add `--session-file` to installation and
implement `security match cleanup`. A dedicated cleanup command can coordinate keychain,
profiles and filesystem ownership while generic keychain deletion remains focused.
The illustrative recipe uses a single shell, registers cleanup before installation and
preserves the original exit status. Replace variable names with your project's names.

```makefile
deploy:
	@set -eu; \
	umask 077; \
	session=$$(mktemp -d); \
	manifest="$$session/signing.json"; \
	cleanup() { \
	    rc=$$?; \
	    trap - EXIT INT TERM; \
	    set +e; \
	    if [ -f "$$manifest" ]; then \
	        executor security match cleanup --session-file "$$manifest" --verbose || { \
	            echo "Signing cleanup failed. Retry with $$manifest" >&2; \
	            exit "$$rc"; \
	        }; \
	    fi; \
	    rm -rf "$$session" || echo "Could not remove $$session" >&2; \
	    exit "$$rc"; \
	}; \
	trap cleanup EXIT; \
	trap 'exit 130' INT; \
	trap 'exit 143' TERM; \
	keychain="executor-$$(uuidgen)"; \
	test ! -e fastlane.json || { echo "Existing fastlane.json takes precedence" >&2; exit 1; }; \
	mkdir "$$session/assets"; \
	executor security match install remote-storage "$(APP)" \
	    --type AppStore --platform iOS --keychain "$$keychain" \
	    --directory "$$session/assets" --session-file "$$manifest" --verbose; \
	token=$$(cat "$(API_TOKEN_JSON)"); \
	FASTLANE_API_TOKEN_JSON="$$token" executor deploy run "$(BUILD)" "$(VERSION)" \
	    --scheme "$(SCHEME)" --platform iOS --keychain "$$keychain" \
	    --archive-path "$$session/archive" --export-archive-path "$$session/export" \
	    --export-options-plist "$(EXPORT_OPTIONS_PLIST)" --verbose
```

This example deletes archives, IPAs and dSYMs with the temporary session. Choose persistent,
per-build output roots if CI must retain them. Cleanup failure keeps the manifest for
recovery and logs an error. A successful deploy still returns zero under the requested
exit-status policy. A hard kill cannot run a shell trap, so support manual cleanup by manifest.

## Implementation order

- [x] **1.** Fix path parsing and generic deletion. Protect login and the real default.
- [ ] **2.** Add private session persistence, ownership checks and retryable restoration.
- [x] **3.** Stage and validate all signing assets before changing user state.
- [x] **4.** Move search-list registration after successful profile installation.
- [ ] **5.** Isolate outputs and fix token ownership.
- [ ] **6.** Add session cleanup, integrate the Makefile and run failure-path tests.
- [ ] **7.** Finish S3 filtering, dependency pagination and logging coverage.

Follow [CLAUDE.md](../CLAUDE.md) throughout. Expose a public service protocol and
`*Factory.make(...)`, with an internal `*Default` implementation. Inject dependencies.
Pass `logger: any LoggerWrapper` and `verbose: Bool = false` through public orchestration.
Use named private functions, component-prefixed debug messages before and after each
operation, and error logging with propagation. Preserve command redaction. Avoid generic
step wrappers and catch blocks used only to repeat an error.

## Acceptance tests

Use Swift Testing with recording protocol mocks. Extend the existing
[keychain tests](../Tests/SecurityKitTests/Services/KeychainServices/KeychainServicesDefaultTests.swift),
[certificate tests](../Tests/SecurityKitTests/MatchServicesInstallCertificatesTests.swift),
[profile tests](../Tests/SecurityKitTests/MatchServicesInstallProfilesTests.swift) and
[remote source tests](../Tests/SecurityKitTests/MatchSourceRemoteStorageTests.swift).

Add a passing and a failing binary integration case for **each changed command** in
[Tests/IntegrationTests](../Tests/IntegrationTests). Check both nonzero status and the
specific failure message. Use isolated macOS fixtures and a controlled upload substitute.

| Scenario | Required outcome |
|---|---|
| Successful deployment | Exact original search-list order and default. No session secrets. |
| Invalid encryption password, P12 or missing profile | No keychain creation or profile mutation. |
| Import or profile replacement fails halfway | Owned resources removed and original bytes restored. |
| Archive, export or upload fails | Original status preserved. Cleanup still runs. |
| Cleanup fails once | Other restoration steps attempted. Retry succeeds from the manifest. |
| Unrelated keychains, profiles and API files exist | All remain intact. |

Compare the following output before and after each scenario in an isolated test account.

```bash
security list-keychains -d user
security default-keychain -d user
```

Run the repository checks after implementing the fixes.

```bash
mise run test
mise run test-integration
mise run lint
```

Review [the S3 smoke script](../.github/scripts/check_match_s3_fetch.sh#L359) before running it.
Its cleanup assumes login as the default. Update it to restore the captured state first.
