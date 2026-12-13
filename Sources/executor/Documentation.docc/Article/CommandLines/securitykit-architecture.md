# SecurityKit architecture

How `executor security match` fetches signing material from a backend and installs it via the keychain, with step-by-step flow diagrams.

## Overview

`executor security match` is the umbrella for fetching and installing Apple code-signing material — `.cer`/`.p12` certificates and `.mobileprovision`/`.provisionprofile` provisioning profiles. It splits responsibilities across two service layers:

| Layer            | Protocol           | Responsibility                                                          |
|------------------|--------------------|-------------------------------------------------------------------------|
| Fetch (source)   | `MatchSource`      | Pulls signing material from a remote backend into a local directory.    |
| Install (sinks)  | `MatchServices`    | Orchestrates fetch + writes profiles to `~/Library/MobileDevice/...` + imports certificates into the keychain. |
| Keychain shell   | `KeychainServices` | Wraps every `/usr/bin/security ...` invocation (unlock, import, find, etc.). |

The CLI offers three sources. S3 and Git share `MatchSourceRemoteStorage`, which reads encrypted files through the `SigningAssetStore` protocol. The Apple Developer API has its own `MatchSource` implementation. See <doc:match-git> for the Git workflow.

Read the **Extension points** section at the bottom before adding a new backend or a new shell command.

## High-level architecture

```mermaid
flowchart LR
    CLI[executor security match]
    Sub{certs / profiles / install / delete-profiles}
    Factory[MatchSourceFactory + MatchServicesFactory]
    MS[MatchServicesDefault]
    KS[KeychainServicesDefault]
    Source{MatchSource backend}
    RS[MatchSourceRemoteStorage]
    AD[MatchSourceAppleDeveloperAPI]
    FS[~/Library/MobileDevice/Provisioning Profiles]
    KC[~/Library/Keychains/login.keychain-db]

    CLI --> Sub --> Factory
    Factory --> MS
    Factory --> KS
    MS --> Source
    Source -->|remote-storage or git| RS
    RS --> S3[S3SigningAssetStore]
    RS --> Git[GitSigningAssetStore]
    Source -->|"apple-developer-api" subcommand| AD
    MS -->|install profiles| FS
    MS -->|import cert| KS
    KS -->|/usr/bin/security| KC
```

Key files:

- CLI: `Sources/executor/Security/SubCommands/Match.swift`
- Match service: `Sources/SecurityKit/Services/MatchServices.swift`
- Keychain service: `Sources/SecurityKit/Services/KeychainServices.swift`
- Source protocol + factory: `Sources/SecurityKit/Services/MatchSource/`
- Source impls: `Sources/SecurityKit/Services/MatchSource/Implementations/`

`MatchServicesDefault` is injected with three collaborators — a `MatchSource`, a `KeychainServices`, and a `FileManagerProtocol`. None of them are owned; all are passed in by the CLI layer, which keeps the service trivially testable.

## Mode 1 — Install certificates

The certificate install path: fetch `.cer`/`.p12` files, unlock the target keychain, and import each cert (unless it's already there).

```mermaid
sequenceDiagram
    participant CLI as Match.certs/install
    participant MS as MatchServicesDefault
    participant Src as MatchSource
    participant KS as KeychainServices
    participant Sec as /usr/bin/security

    CLI->>MS: installCertificates(appName, type, dir, password, keychain)
    MS->>MS: guard machinePassword != nil
    MS->>Src: fetchCertificates(appName, type, into: dir)
    Src-->>MS: [AbsolutePath] cert files
    MS->>MS: group by parent directory
    alt keychain argument provided
        MS->>KS: keychainPath(name: keychain)
    else
        MS->>KS: defaultKeychain(.user)
    end
    KS-->>MS: keychainPath
    MS->>KS: unlockKeychain(name, using: password)
    KS->>Sec: security unlock-keychain -p <pw> <keychain>
    loop for each cert file
        MS->>MS: canImportCert(file, keychainPath)
        MS->>MS: openssl x509 -inform DER → .pem
        MS->>MS: read common name from PEM
        MS->>KS: findCertificate(named, in: keychain)
        KS->>Sec: security find-certificate -c "<name>" <keychain>
        Sec-->>KS: exit code (0 = found, non-zero = missing)
        alt cert missing
            MS->>KS: importCertificate(file, into: keychain, password)
            KS->>Sec: security import <file> -k <keychain> -P <pw> -T codesign -T security
        else cert already present
            MS->>MS: skip
        end
    end
```

Key invariants:

- `machinePassword == nil` → throws `SecurityError.notFoundMachinePassword` before any fetch happens.
- The keychain is unlocked **once**, before the import loop.
- Each cert is checked against `findCertificate` before importing — keeps the operation idempotent and avoids the "two identical certs" confusion in `security find-identity` output.

## Mode 5 — Two-step deploy (`match install --keychain` + `deploy run --keychain`)

For CI pipelines that want to keep cert provisioning and shipping as separate stages, the keychain can be created and populated up front, then re-used by `deploy run`:

```bash
# Step 0 (once per build): create the keychain.
executor security keychain create build --password "$KEY_PASSWORD"

# Step 1: fetch + install certs and provisioning profiles into "build".
#   (writes into the keychain only — does NOT modify the search list)
# `remote-storage` is the default subcommand and can be omitted.
executor security match install remote-storage "$BUNDLE_ID" \
    --keychain build \
    --type appstore

# Step 2: archive + export + notarize + Sentry upload, with codesign pointed at "build".
#   (temporarily prepends "build" to the user search list for the duration of the run,
#    restores the original search list when finished — keychain itself is not deleted)
executor deploy run "$BUILD_NUMBER" "$VERSION" \
    --scheme MyApp \
    --platform iOS \
    --export-options-plist ./export_options.plist \
    --sentry-project-id MyApp \
    --keychain build \
    --verbose

# Step 3 (optional): tear the keychain down.
executor security keychain delete build
```

```mermaid
sequenceDiagram
    participant CLI as deploy run (--keychain build)
    participant Sess as ExternalKeychainUsage.run
    participant KS as KeychainServices
    participant Deploy as DeployServiceDefault
    participant Sec as /usr/bin/security

    CLI->>Sess: run(keychainName: build, password)
    Sess->>KS: listKeychain(.user)
    KS->>Sec: security list-keychain -d user
    Sec-->>KS: existing search list
    Sess->>KS: unlockKeychain(build, password)
    Sess->>KS: setSearchList([build] + previous, .user)
    Sess->>KS: setKeyPartitionListForAppleTools(build, password)
    Sess->>Deploy: factory.deploy(parameters)
    Deploy-->>Sess: ok / throws
    Sess->>KS: setSearchList(previous, .user)  -- always
```

Difference from **Mode 4** (`xcodebuild archive --with-build-keychain`):

- Mode 4 owns the **full lifecycle** — creates the keychain, installs certs, deletes the keychain.
- Mode 5 owns **only the search-list window** — the keychain itself is created and torn down by the caller. Certs persist between commands.
- Mode 4 is the right choice for one-shot ephemeral CI jobs. Mode 5 is the right choice when you want to install certs once and run multiple commands (archive + deploy + Sentry upload + …) against the same keychain.

The orchestration lives in `Sources/SecurityKit/Services/ExternalKeychainUsage/ExternalKeychainUsage` and is unit-tested at `Tests/SecurityKitTests/ExternalKeychainSessionTests.swift`. The CLI plumbing is at `Sources/executor/XcodeDeploy/SubCommands/Deploy.swift`.

## Mode 4 — Ephemeral build keychain (`xcodebuild archive --with-build-keychain`)

CI-friendly variant: instead of installing certs into the user login keychain, `xcodebuild archive --with-build-keychain` creates a unique throwaway keychain, prepends it to the user search list, installs certs into it, runs the archive, then restores the search list and deletes the keychain — **always**, including on archive failure (override with `--keep-keychain-on-failure` for debugging).

```mermaid
sequenceDiagram
    participant CLI as Archive (--with-build-keychain)
    participant Sess as BuildKeychainSession.run
    participant KS as KeychainServices
    participant MS as MatchServicesDefault
    participant XB as xcodebuild archive
    participant Sec as /usr/bin/security

    CLI->>Sess: run(keychainService, matchService, appName, certType, machinePassword, body)
    Sess->>KS: listKeychain(.user)
    KS->>Sec: security list-keychain -d user
    Sec-->>KS: existing search list
    Sess->>KS: createKeychain(executor-build-<uuid>, password)
    KS->>Sec: security create-keychain -p <pw> <path>
    Sess->>KS: unlockKeychain(executor-build-<uuid>, password)
    KS->>Sec: security unlock-keychain -p <pw> <path>
    Sess->>KS: setSearchList([new] + previous, .user)
    KS->>Sec: security list-keychain -d user -s <new> <previous...>
    Sess->>KS: setKeyPartitionListForAppleTools(executor-build-<uuid>, password)
    KS->>Sec: security set-key-partition-list -S apple-tool:,apple: -k <pw> <path>
    Sess->>MS: installCertificates(keychain: executor-build-<uuid>)
    MS-->>Sess: ok
    Sess->>XB: body() — runs xcodebuild archive
    XB-->>Sess: ok
    Sess->>KS: setSearchList(previous, .user)  -- restore
    Sess->>KS: deleteKeychain(executor-build-<uuid>)  -- remove
```

Naming: `executor-build-<8-char-uuid>` (e.g. `executor-build-a3f7b921`). The throwaway keychain password is a fresh `UUID().uuidString` generated per run — never persisted.

Failure handling: any throw from inside `body` or from the install step still runs the cleanup pair (`setSearchList(previous)` + `deleteKeychain`). Pass `--keep-keychain-on-failure` to skip the cleanup on failure for post-mortem inspection — the search-list restore is also skipped in that case, so the keychain stays visible to codesign until you delete it manually.

The orchestration lives in `Sources/SecurityKit/Services/BuildKeychainSession.swift` and is unit-tested at `Tests/SecurityKitTests/BuildKeychainSessionTests.swift`. The CLI plumbing is at `Sources/executor/XcodeBuild/Sub-Commands/Archive.swift`.

## Mode 2 — Install profiles

Provisioning profiles are file-system artefacts — no keychain involvement.

```mermaid
sequenceDiagram
    participant CLI as Match.profiles/install
    participant MS as MatchServicesDefault
    participant Src as MatchSource
    participant FM as FileManager
    participant Dir as ~/Library/MobileDevice/Provisioning Profiles

    CLI->>MS: installProfiles(appName, type, dir)
    MS->>Src: fetchProfiles(appName, type, into: dir)
    Src-->>MS: [AbsolutePath] profile files
    MS->>FM: createDirectory(at: profilesDirectory, withIntermediateDirectories: true)
    loop for each profile file
        MS->>FM: fileExists(at: target)
        alt already exists
            MS->>FM: removeItem(at: target)
        end
        MS->>FM: moveItem(from: fetchedFile, to: target)
    end
```

`profilesDirectory` is `~/Library/MobileDevice/Provisioning Profiles` (see `AbsolutePath.profilesDirectory` in `KeychainServices.swift`).

## Mode 3 — Dry-run

`--dry-run` short-circuits the install side. The fetch happens, the files land in `--directory`, and a printer (`MatchDryRunPrinter`) reports what *would* have been imported. **No keychain operations occur.**

```mermaid
sequenceDiagram
    participant CLI as Match.* --dry-run
    participant MS as MatchServicesDefault (skipped)
    participant Src as MatchSource
    participant Printer as MatchDryRunPrinter

    CLI->>Src: dryRunCertificates / dryRunProfiles
    Src-->>CLI: DryRunReport (matched, unmatched, localFiles)
    CLI->>Printer: report(matched, unmatched)
    Note over MS: KeychainServices is NOT instantiated for dry-run
```

The dry-run report records the regex used, the matched/unmatched objects on the remote side, and the local files actually fetched. See `Sources/SecurityKit/Models/DryRunReport.swift`.

## Sources: where fetched files come from

### `git`

Executor locates Git with `searchPathForCLI(withName: "git")` and checks `git --version`. It clones one branch over HTTPS using an askpass helper. The Git store indexes regular files in the requested team’s certs and profiles directories and reads each blob by object ID. The factory removes the temporary workspace after the operation.

### `remote-storage` (default)

```mermaid
sequenceDiagram
    participant Src as MatchSourceRemoteStorage
    participant S3 as AWS S3
    participant Enc as EncryptionService

    Src->>S3: list objects under prefix
    S3-->>Src: [object keys]
    Src->>Src: filter by regex (cert path pattern)
    loop for each match
        Src->>S3: download object
        S3-->>Src: encrypted bytes
        Src->>Enc: decrypt(bytes)
        Enc-->>Src: plaintext bytes
        Src->>Src: write to <directory>/<filename>
    end
    Src-->>caller: [AbsolutePath]
```

Encryption uses a project-defined symmetric scheme — see `Sources/SecurityKit/Services/EncryptionService.swift`. The decryption secret is sourced from `ENCRYPTION_SECRET`.

### `apple-developer-api`

```mermaid
sequenceDiagram
    participant Src as MatchSourceAppleDeveloperAPI
    participant ASC as App Store Connect API
    participant Creds as AppleAPICredentials

    Src->>Creds: resolve(issuerId, keyId, privateKey)
    Creds-->>Src: signed JWT
    Src->>ASC: GET /v1/certificates?filter[certificateType]=...
    ASC-->>Src: [Certificate]
    Src->>Src: filter / select per match type
    loop for each selected cert
        Src->>ASC: download (.cer)
        ASC-->>Src: bytes
        Src->>Src: write to <directory>/<filename>
    end
    Src-->>caller: [AbsolutePath]
```

Credentials are resolved from env vars (`APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_PRIVATE_KEY`). See `Sources/SecurityKit/Models/AppleAPICredentialsResolver.swift`.

The same resolver is also reused by `executor deploy run`, `executor deploy notarize xcode`, and `executor deploy notarize spm` via the `--issuer-id` / `--private-key-id` / `--private-key` flags (or the matching `APP_STORE_CONNECT_API_KEY_*` env vars). When neither a flag nor an env var is set, those commands fall back to the legacy Fastlane JSON path (`./fastlane.json` or `FASTLANE_API_TOKEN_JSON`). Use `executor deploy apple-token resolve` to drive the resolution end-to-end without performing an archive/upload.

## KeychainServices — the full surface

```mermaid
classDiagram
    class KeychainServices {
        <<protocol>>
        +createKeychain(name, password) AbsolutePath
        +unlockKeychain(name, password)
        +lockKeychain(name)
        +deleteKeychain(name)
        +listKeychain(domain) [String]
        +defaultKeychain(domain) AbsolutePath
        +checkKeychainUnlocked(name) Bool
        +keychainPath(name) AbsolutePath
        +setKeyPartitionList(list, keychain, password)
        +setKeyPartitionListForAppleTools(keychain, password)
        +importCertificate(file, keychain, password)
        +findCertificate(name, keychain) Bool
    }
    class KeychainServicesDefault {
        -logger
        -verbose
    }
    KeychainServicesDefault ..|> KeychainServices
```

Every protocol method ultimately runs `/usr/bin/security <subcommand>` via `CommandRunner.runZsh`. The default implementation is a thin, stateless wrapper — no caching, no retry, no platform conditionals. The protocol abstraction exists for:

1. **Testability** — `Tests/SecurityKitTests/Mocks/KeychainServicesMock.swift` is the seam consumers use.
2. **One place to evolve** — when Apple changes `security` flags between macOS versions, you change one file.

## Data models

```mermaid
classDiagram
    class MatchCertType {
        <<enum>>
        appstore
        adhoc
        enterprise
        development
    }
    class MatchParameters {
        host
        accessKeyID
        secretKey
        bucket
        timeout
        region
    }
    class DryRunReport {
        kind
        pattern
        matched
        unmatched
        localFiles
    }
    class KeychainDomain {
        <<enum>>
        user
        system
        common
        dynamic
    }

    MatchCertType --> MatchParameters : "used by"
    DryRunReport --> MatchCertType : "kind"
```

## Shared contracts

### Where keychain mutations happen

Only **one** place in the codebase mutates the user's keychain: `KeychainServicesDefault`. Two methods that used to bypass it via inline `CommandRunner.runZsh` calls in `MatchServices` (`security import`, `security find-certificate`) are now wrapped behind `KeychainServices.importCertificate` and `KeychainServices.findCertificate`. Do not add a third escape hatch — extend the protocol.

### Idempotency

`installCertificates` is safe to re-run: `findCertificate` short-circuits already-imported certs. `installProfiles` removes-then-moves, so re-running overwrites without erroring.

### Error handling

- `SecurityError.notFoundMachinePassword` — install attempted with `machinePassword == nil`.
- `SecurityError.canNotReadNameFromPEM` — cert file converted to PEM but no `commonName` extracted.
- `SecurityError.notFoundEncryptionPassword` — missing `ENCRYPTION_SECRET` for Git or S3.
- `SecurityError.missingAppStoreConnect*` — missing App Store Connect env vars.
- Underlying `CommandRunner` errors bubble up untranslated — callers see the raw `security` / `openssl` stderr.

## Extension points

Where to plug in when adding new SecurityKit features:

### Add a new `MatchSource` backend (e.g. local-filesystem, GitHub Releases)

1. Create `Sources/SecurityKit/Services/MatchSource/Implementations/MatchSourceMyBackend.swift` conforming to `MatchSource`.
2. Implement `fetchCertificates`, `fetchProfiles`, `dryRunCertificates`, `dryRunProfiles`.
3. Add a `make<MyBackend>` static helper on `MatchSourceFactory` so the CLI can construct it from arguments.
4. Add a `my-backend` sub-subcommand under each of `MatchFactory.Certs`, `MatchFactory.Profiles`, and `MatchFactory.Install` in `Sources/executor/Security/SubCommands/Match.swift`, mirroring the existing `RemoteStorage` and `AppleDeveloperAPI` leaves. Add a matching `MyBackendMatchParameters` argument group + free-function factory in `Sources/executor/Security/MatchParameters.swift`.
5. Mirror `Tests/SecurityKitTests/MatchSourceRemoteStorageTests.swift` for testing.

### Add a new keychain shell command (e.g. `security export`)

1. Extend the `KeychainServices` protocol in `Sources/SecurityKit/Services/KeychainServices.swift`.
2. Implement it in `KeychainServicesDefault` using `CommandRunner.runZsh` with `"/usr/bin/security"` as the first arg — match the existing pattern (logger before/after, `verbose` flag passed through).
3. Add the method to `KeychainServicesMock` in `Tests/SecurityKitTests/Mocks/KeychainServicesMock.swift` so existing tests keep compiling.
4. Use the new method from `MatchServices` (or a new service) — do **not** call `CommandRunner.runZsh` with `/usr/bin/security` from anywhere else.
5. (Optional) Expose it as an `executor security keychain <subcommand>` so `Scripts/check_keychain.sh` can smoke-test it. Mirror the existing 6 subcommands in `Sources/executor/Security/SubCommands/Keychain.swift`.

### Add support for a different keychain (per-build keychains, CI keychain)

The `keychain: String?` argument on `installCertificates` already accepts a name; passing `nil` falls back to `defaultKeychain(.user)`. If you want to create the keychain at install time, call `keychainService.createKeychain(name:using:)` from the CLI layer before invoking `MatchServices`.

### Add a new cert type (e.g. `MAC_INSTALLER_DISTRIBUTION`)

`MatchCertType` is the central enum (`Sources/SecurityKit/Services/MatchServices.swift`). Adding a case requires:
1. Defining the App Store Connect filter string in `certificateTypes`.
2. Updating the two `MatchRegex` implementations (`MatchRegexDefault`, `MatchRegexFastlane`) to recognize the new path segment.
3. Smoke-testing `remote-storage`, `git` and `apple-developer-api` source backends with the new value.

## Test seams

- `KeychainServicesMock` (`Tests/SecurityKitTests/Mocks/KeychainServicesMock.swift`) — full protocol coverage, tracks call counts and received arguments for every method.
- `MatchSourceMock` (`Tests/SecurityKitTests/Mocks/MatchSourceMock.swift`) — for stubbing the fetch side.
- `SecurityServicesMock` (`Tests/SecurityKitTests/Mocks/SecurityServicesMock.swift`) — for the `find-identity` flow.
- `BuildKeychainSessionTests` (`Tests/SecurityKitTests/BuildKeychainSessionTests.swift`) — covers the ephemeral-keychain orchestration: ordered create / unlock / setSearchList / setKeyPartitionList / install / body / restore / delete; failure-mode cleanup (with and without `keepOnFailure`).
- `ExternalKeychainSessionTests` (`Tests/SecurityKitTests/ExternalKeychainSessionTests.swift`) — covers the two-step orchestration used by `deploy run --keychain`: unlock + setSearchList + setKeyPartitionList + body + restore; failure-mode still restores; never creates or deletes the keychain.
- `Scripts/check_match_dry_run.sh` — manual pre-release smoke test that exercises S3 and the Apple Developer API against live credentials.
- `Scripts/check_keychain.sh` — manual end-to-end smoke test for the keychain wrapper. Drives `executor security keychain {create,unlock,import,find,lock,delete}` against a throwaway keychain in `.keychain-smoke-output/`, with an `EXIT` trap that always deletes the test keychain. Generates a self-signed cert on the fly via `openssl`.

`KeychainServicesDefault` itself still shells out for real and is not yet unit-tested in isolation — that would require either a `CommandRunner` mock seam (not currently in the codebase) or a custom test keychain in `setUp`. Today the keychain shell calls are exercised end-to-end via `Scripts/check_keychain.sh` and by the consumer tests in `MatchServicesInstallCertificatesTests`.

See `Tests/SecurityKitTests/` for working examples of every pattern.
