# Install signing certificates and profiles

Use `executor security match install` to install signing assets from S3, Git over HTTPS or the Apple Developer API.

## Overview

Choose `git` for <doc:match-git>, `remote-storage` for the S3 workflow in <doc:deploy-ios>, or `apple-developer-api` for App Store Connect. Omitting the source selects S3.

## Environment variables

For Git and S3, supply `ENCRYPTION_SECRET` to decrypt signing files. Full installation requires a dedicated `--keychain`, `KEYCHAIN_PASSWORD` and `P12_PASSWORD`. Match recreates the named build keychain. Use a disposable name.

### S3 settings

- `AWS_ACCESS_KEY_ID`: The AWS access key id
- `AWS_SECRET_ACCESS_KEY`: The AWS secret access key
- `AWS_REGION`: The AWS region the default is `us-west-2`
- `AWS_BUCKET_NAME`: The AWS bucket name the default is `ios-certificates-profiles`
- `AWS_S3_CLIENT_TIMEOUT`: The AWS S3 client timeout the default is `30`
- `AWS_S3_ENDPOINT`: The AWS S3 endpoint the default is `https://s3.amazonaws.com`

For Git credentials, repository layout and branch options, see <doc:match-git>.

### Apple App Store Connect (GitLab CI integration)

When the [GitLab Apple App Store integration](https://docs.gitlab.com/user/project/integrations/apple_app_store/) is enabled on a project, GitLab injects these CI variables — executor consumes them directly, no rename required:

- `APP_STORE_CONNECT_API_KEY_ISSUER_ID` — App Store Connect issuer ID
- `APP_STORE_CONNECT_API_KEY_KEY_ID` — key ID
- `APP_STORE_CONNECT_API_KEY_KEY` — base64-encoded private key
- `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64` — `"true"` (executor decodes the key when truthy; defaults to `true` when the variable is absent)

### Apple App Store Connect (legacy, local dev)

For local development without the GitLab integration, the following raw-PEM variables are still supported as a fallback:

- `APP_STORE_CONNECT_ISSUER_ID`
- `APP_STORE_CONNECT_KEY_ID`
- `APP_STORE_CONNECT_PRIVATE_KEY` — raw PEM (not base64)

The GitLab-aligned variables take precedence when both sets are present.

## Dry-run

`--dry-run` exercises the real fetch path against the configured source and lists every certificate and provisioning profile that *would* be installed, without importing certificates into the keychain and without moving profiles into `~/Library/MobileDevice/Provisioning Profiles/`.

Use it to validate credentials, bundle identifier, and network access before running the real install — useful on CI when you want to fail fast, and on a developer machine when you want to inspect what will land before mutating system state.

Choose the operation and source before the bundle ID.

```text
executor security match certs [remote-storage|git|apple-developer-api] <app-name> --dry-run
executor security match profiles [remote-storage|git|apple-developer-api] <app-name> --dry-run
executor security match install [remote-storage|git|apple-developer-api] <app-name> --dry-run
```

Git removes its temporary files after the audit. S3 and Apple Developer API dry runs leave files in `--directory` for inspection. Each run prints a grouped summary.

```
Dry-run: no certificates were imported and no profiles were installed.

Certificates (1):
  [development]
    /tmp/.../certs/development/development.cer

Profiles (3):
  [markpages]
    /tmp/.../profiles/AppStore/markpages/match_AppStore_….mobileprovision
    /tmp/.../profiles/AppStore/markpages/match_AppStore_…_macos.provisionprofile
    /tmp/.../profiles/AppStore/markpages/match_AppStore_….provisionprofile

Total: 4 file(s) fetched.
```

### Apple Developer API source

Credentials are read from environment variables by default. You can also override any of them on the command line with `--issuer-id` / `--private-key-id` / `--private-key`. Explicit overrides win over both env var sets; if an override is omitted, the resolver falls back to the GitLab CI variables (preferred) then the legacy variables. See the **Environment variables** section above for the full variable list.

> `--private-key` auto-detects its format: values that start with `-----BEGIN` are treated as raw PEM, everything else is base64-decoded. So either of these works:
> - `--private-key "$(cat AuthKey.p8)"` (raw PEM)
> - `--private-key "$(base64 -i AuthKey.p8)"` (base64)

```bash
# Local dev with legacy raw PEM
executor security match install apple-developer-api fr.example.app \
    --dry-run \
    --type Development \
    --directory ./.dryrun-output

# GitLab CI — variables are injected automatically; just invoke
executor security match install apple-developer-api fr.example.app \
    --dry-run --type Development
```

### Remote storage source

`remote-storage` is the default subcommand, so the slug can be omitted:

```bash
export AWS_S3_ENDPOINT="https://s3.eu-north-1.amazonaws.com"
export AWS_ACCESS_KEY_ID="…"
export AWS_SECRET_ACCESS_KEY="…"
export AWS_BUCKET_NAME="ios-certificates-profiles"
export ENCRYPTION_SECRET="…"

# Implicit (defaults to remote-storage):
executor security match install example \
    --dry-run \
    --type AppStore \
    --directory ./.dryrun-output

# Explicit:
executor security match install remote-storage example \
    --dry-run \
    --type AppStore \
    --directory ./.dryrun-output
```

> A ready-to-run wrapper that exercises S3 and the Apple Developer API and asserts no keychain mutation lives at `Scripts/check_match_dry_run.sh`.

## Post-install summary

After a successful (non-`--dry-run`) install, the command prints a structured summary covering profiles installed, certificates imported, and the resulting keychain snapshot. The summary always prints; `--verbose` only controls the underlying debug log detail.

Sample output:

```
Install complete.

Profiles installed (2):
  - match_AppStore_fr.example.app.mobileprovision
    → /Users/.../Library/Developer/Xcode/UserData/Provisioning Profiles/match_AppStore_fr.example.app.mobileprovision
  - match_AppStore_fr.example.app_macos.provisionprofile
    → /Users/.../Library/Developer/Xcode/UserData/Provisioning Profiles/match_AppStore_fr.example.app_macos.provisionprofile

Certificates imported (1) into /Users/.../Library/Keychains/build.keychain-db:
  - distribution.p12

Keychain now contains (2 identities):
  1) ABCDEF1234567890ABCDEF1234567890ABCDEF12  "Apple Distribution: Acme (TEAM123456)"
  2) FEDCBA0987654321FEDCBA0987654321FEDCBA09  "Apple Development: Acme (TEAM123456)"

Total: 3 artefacts installed this run.
```

The "Keychain now contains" block mirrors `security find-identity -v` output line-for-line — copy a SHA1 directly into `codesign --sign <hash>` to test.

To re-inspect the keychain on demand later, use the standalone leaf:

```bash
executor security keychain list-certs <keychain-name> --keychain-password <pw>
```

It prints the same identity format and accepts `--keychain-password` (with env fallback `KEYCHAIN_PASSWORD` then `KEY_PASSWORD`) so it can unlock the keychain before listing. Run `Scripts/check_keychain_list_certs.sh --name <name> --password <pw>` for a local smoke check that also cross-validates against `/usr/bin/security find-identity -v`.

## How it works under the hood — manual reproduction

Match uses the Git CLI for the Git source, OpenSSL for signing material and macOS security tools for keychain operations. The diagrams summarize the workflow.

### High-level pipeline

```mermaid
flowchart TD
    Start[Select source] --> Fetch[Fetch from Git, S3 or Apple Developer API]
    Fetch --> DryRun{Dry run?}
    DryRun -- yes --> Report[Report selection without installing]
    DryRun -- no --> Validate[Validate identity and profiles]
    Validate --> Create[Recreate dedicated build keychain]
    Create --> InstallProf[Install profiles and unlock build keychain]
    InstallProf --> Sort

    Sort[sort cert files: .cer first, .p12 last<br/>so .p12 identity wins the final state] --> Loop{next file?}

    Loop -- .cer --> ExtractCer[openssl x509 -inform DER -in cert.cer -out tmp.pem -outform PEM<br/>read CN from PEM]
    Loop -- .p12 --> ExtractP12[openssl pkcs12 -in cert.p12 -nokeys -clcerts -nodes -password pass:P12PW -out tmp.pem<br/>read CN from PEM]
    Loop -- none --> Snapshot

    ExtractCer --> DeleteExistingCer
    ExtractP12 --> DeleteExistingP12

    DeleteExistingCer[security delete-identity -c CN &lt;keychain&gt;<br/>security delete-certificate -c CN &lt;keychain&gt;] --> ImportCer
    DeleteExistingP12[security delete-identity -c CN &lt;keychain&gt;<br/>security delete-certificate -c CN &lt;keychain&gt;] --> ImportP12

    ImportCer[security import cert.cer<br/>-k &lt;keychain&gt; -P MACHINE_PW<br/>-T /usr/bin/codesign -T /usr/bin/security] --> Loop
    ImportP12[security import cert.p12<br/>-k &lt;keychain&gt; -P P12_PW<br/>-T /usr/bin/codesign -T /usr/bin/security] --> Loop

    Snapshot[security find-identity -p basic &lt;keychain&gt;] --> Report
    Report([print install summary])
```

### CLI invocation sequence (per-component view)

```mermaid
sequenceDiagram
    autonumber
    participant U as User / CI
    participant E as executor
    participant S3 as Git / S3 / App Store Connect
    participant SEC as /usr/bin/security
    participant SSL as /usr/bin/openssl
    participant KC as ~/Library/Keychains
    participant PROF as ~/Library/Developer/Xcode/UserData/Provisioning Profiles

    U->>E: match install [source] <bundle-id> --keychain build --keychain-password PW --p12-password P12PW

    E->>S3: fetch selected signing files
    S3-->>E: signing files
    E->>E: decrypt Git or S3 files and validate signing assets
    E->>KC: recreate dedicated build keychain

    rect rgb(245, 245, 245)
    note over E: Profile install
    E->>PROF: mv *.mobileprovision *.provisionprofile → Provisioning Profiles/
    end

    rect rgb(245, 245, 245)
    note over E: Cert install (sorted .cer before .p12)
    E->>SEC: unlock-keychain -p PW ~/Library/Keychains/build.keychain-db

    loop for each .cer (first), then each .p12 (last)
        alt .cer
            E->>SSL: openssl x509 -inform DER -in cert.cer -out tmp.pem -outform PEM
        else .p12
            E->>SSL: openssl pkcs12 -in cert.p12 -nokeys -clcerts -nodes -password pass:P12PW -out tmp.pem
        end
        SSL-->>E: tmp.pem
        E->>E: parse CN from PEM via NIOSSLCertificate
        E->>SEC: delete-identity -c "<CN>" <keychain>
        SEC-->>E: 0 (or non-zero "no match" → swallowed)
        E->>SEC: delete-certificate -c "<CN>" <keychain>
        SEC-->>E: 0 (or non-zero "no match" → swallowed)
        alt .cer
            E->>SEC: import cert.cer -k <keychain> -P MACHINE_PW -T /usr/bin/codesign -T /usr/bin/security
        else .p12
            E->>SEC: import cert.p12 -k <keychain> -P P12PW -T /usr/bin/codesign -T /usr/bin/security
        end
    end
    end

    rect rgb(245, 245, 245)
    note over E: Snapshot
    E->>SEC: find-identity -p basic <keychain>
    SEC-->>E: identity list
    end

    E-->>U: install summary (profiles, certs, identities)
```

### Manual reproduction — exact shell commands

Setting:

```bash
KEYCHAIN_PATH="$HOME/Library/Keychains/build.keychain-db"
KEYCHAIN_PW="build-pw"          # the password you'd pass to --keychain-password
MACHINE_PW="$KEY_PASSWORD"      # decrypts .p12 if no separate --p12-password
P12_PW="$P12_PASSWORD"          # the .p12 archive password (or --p12-password)
CN_CER="Apple Development: Acme (TEAM123456)"   # discovered in step 5a
CN_P12="Apple Distribution: Acme (TEAM123456)"  # discovered in step 5b
CER="./certs/development/development.cer"
P12="./certs/distribution/distribution.p12"
PROFILE="./profiles/AppStore/myapp/match_AppStore_myapp.mobileprovision"
```

1. **Keychain setup** — delete the previous build keychain (only if it's not `login`) and create a fresh one.

   ```bash
   # Capture the current user search list so we don't lose other keychains
   /usr/bin/security list-keychain -d user

   # Remove the build keychain from the search list (paste back everything except the build path)
   /usr/bin/security list-keychain -d user -s \
       "$HOME/Library/Keychains/build.keychain-db"
       # ... add other paths from the previous output, omit the build keychain

   # Destroy the previous build keychain
   /usr/bin/security delete-keychain "$KEYCHAIN_PATH"

   # Create a fresh one
   /usr/bin/security create-keychain -p "$KEYCHAIN_PW" "$KEYCHAIN_PATH"
   ```

   Full installation requires a dedicated build keychain. Executor rejects the login keychain.

2. **Fetch artifacts** — this is the source-specific step, outside `security`/`openssl`:
   - For `git`, follow <doc:match-git> to fetch and decrypt a branch snapshot.
   - `remote-storage`: `aws s3 cp s3://<bucket>/<key> .` then decrypt each file with the project's encryption helper using `$ENCRYPTION_SECRET`.
   - `apple-developer-api`: HTTPS calls to App Store Connect (JWT-signed using `APP_STORE_CONNECT_*`) to download the cert + profile blobs. No shell equivalent provided here — re-use the CLI for this step.

3. **Install profiles** — move every `.mobileprovision` / `.provisionprofile` into Xcode's discovery directory:

   ```bash
   mkdir -p "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
   mv "$PROFILE" "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles/"
   ```

4. **Unlock the keychain** before any import:

   ```bash
   /usr/bin/security unlock-keychain -p "$KEYCHAIN_PW" "$KEYCHAIN_PATH"
   ```

5. **Extract the Common Name** from each cert artifact. Always process `.cer` files before `.p12` files so the `.p12` (cert + private key = identity) is the final writer.

   a. For `.cer` (DER-encoded X.509):

   ```bash
   /usr/bin/openssl x509 -inform DER -in "$CER" -out /tmp/cer.pem -outform PEM
   # Read the CN:
   /usr/bin/openssl x509 -in /tmp/cer.pem -noout -subject \
       | sed -E 's/.*CN ?= ?([^,/]+).*/\1/'
   ```

   b. For `.p12` (PKCS#12 archive):

   ```bash
   /usr/bin/openssl pkcs12 -in "$P12" -nokeys -clcerts -nodes \
       -password "pass:$P12_PW" -out /tmp/p12.pem
   /usr/bin/openssl x509 -in /tmp/p12.pem -noout -subject \
       | sed -E 's/.*CN ?= ?([^,/]+).*/\1/'
   ```

   `executor` reads the CN by parsing the PEM with SwiftNIO's `NIOSSLCertificate` — the `openssl x509 -noout -subject` invocation above is the shell-only equivalent.

6. **Delete any existing cert / identity with the same CN** — both commands are idempotent (non-zero exit when nothing matches is the "clean" case):

   ```bash
   /usr/bin/security delete-identity    -c "$CN_CER" "$KEYCHAIN_PATH" || true
   /usr/bin/security delete-certificate -c "$CN_CER" "$KEYCHAIN_PATH" || true
   ```

   `delete-identity` clears the cert + private-key pair (from a previous `.p12`
   import). `delete-certificate` clears any leftover standalone cert (from a
   previous `.cer` import). The CLI runs both for every artifact regardless of
   which one is actually present.

7. **Import the artifact** with codesign/security trust grants:

   ```bash
   # .cer (machine password is the conventional -P value; .cer carries no key)
   /usr/bin/security import "$CER" \
       -k "$KEYCHAIN_PATH" \
       -P "$MACHINE_PW" \
       -T /usr/bin/codesign \
       -T /usr/bin/security

   # .p12 (use the archive-specific password)
   /usr/bin/security import "$P12" \
       -k "$KEYCHAIN_PATH" \
       -P "$P12_PW" \
       -T /usr/bin/codesign \
       -T /usr/bin/security
   ```

   Repeat steps 5–7 once per cert file. With `.cer` first then `.p12`, the final
   keychain state has the full identity (cert + private key) for each CN.

8. **Snapshot the result** — what the CLI's "Keychain now contains" section
   prints:

   ```bash
   /usr/bin/security find-identity -p basic "$KEYCHAIN_PATH"
   ```

9. **(Optional) make the keychain visible to codesign / xcodebuild** during a
   build by prepending it to the user search list and setting the partition list:

   ```bash
   # Prepend build keychain to the search list (so codesign finds the identity)
   /usr/bin/security list-keychain -d user -s \
       "$KEYCHAIN_PATH" \
       "$HOME/Library/Keychains/build.keychain-db"

   # Allow Apple tools (codesign, productsign, …) to access the private key
   # without an interactive password prompt
   /usr/bin/security set-key-partition-list \
       -S apple-tool:,apple: \
       -k "$KEYCHAIN_PW" \
       "$KEYCHAIN_PATH"
   ```

   `executor deploy run --keychain build` does steps 9 + the `xcodebuild
   archive` automatically; see `ExternalKeychainUsage` in `SecurityKit/`.

### Cross-reference

| Manual step | Source location |
|-------------|-----------------|
| 1 (keychain setup) | `Sources/executor/Security/SubCommands/Match/MatchInstall/MatchOrchestrator+runInstall.swift` — `setupKeychain`, `deselectAndDeleteKeychain` |
| 2 (fetch) | `Sources/SecurityKit/Services/MatchSource/Implementations/MatchSourceRemoteStorage.swift` / `MatchSourceAppleDeveloperAPI.swift` |
| 3 (profile install) | `MatchServicesDefault.installProfiles` |
| 4 (unlock) | `MatchServicesDefault.unlockTargetKeychain` |
| 5 (extract CN) | `MatchServicesDefault.extractCommonName(fromCer:)` / `(fromP12:password:)` |
| 6 (delete existing) | `KeychainServicesDefault.deleteCertificateAndIdentity` |
| 7 (import) | `KeychainServicesDefault.importCertificate` / `importP12` |
| 8 (snapshot) | `KeychainServicesDefault.listCertificates` |
| 9 (make visible — deploy only) | `Sources/SecurityKit/Services/ExternalKeychainUsage/ExternalKeychainUsage.swift` |

## Command help

Use the source-specific help to see all available options.

```bash
executor security match install git --help
executor security match install remote-storage --help
executor security match install apple-developer-api --help
```

The same source choices apply to `certs` and `profiles`. The `delete-profiles` command works locally without a source.
