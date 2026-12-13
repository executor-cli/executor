# Notarize a SwiftPM command-line tool

Build a universal macOS executable, sign it with Developer ID, and distribute it in a notarized installer.

## Choose a workflow

Use the NotaryCLI fixture to try the full process with a disposable signing keychain. If your signing identities are already available, skip to **Package your own executable**.

The `pkg` workflow submits the signed installer to Apple and waits for acceptance before stapling the ticket. The `zip` workflow packages a signed executable without submitting it for notarization.

## Try the fixture without credentials

Start in the Executor repository root on macOS with mise, Python 3 and full Xcode installed. Check the selected Xcode tools, then run the release smoke test.

```bash
xcrun --find notarytool
xcrun --find stapler
mise run notary-cli:smoke
```

Look for `Release smoke test passed`. This builds `notary-hello` and checks its greeting with and without a name. It does not use a keychain or submit anything to Apple.

## Set up the signing environment

From the repository root, enter the fixture and prepare its settings.

```bash
cd Fixtures/SPM/NotaryCLI
mise run setup
```

Setup creates an ignored `.env` from `.env.dist` if needed. It uses the repository's `.build/release/executor`, building it if missing. To use a particular binary, export `EXECUTOR_BIN` with its absolute path before setup. If you have an older release build, run `mise run build` at the repository root to refresh it.

Populate the local `.env` using your secret manager. Keep the tracked template free of real credentials.

| Settings | What to provide |
| --- | --- |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | Read access to list and fetch the encrypted Match objects |
| `AWS_BUCKET_NAME`, `AWS_REGION`, `AWS_S3_ENDPOINT` | Bucket, region and HTTPS endpoint for the signing collection |
| `TEAM_APPLE_ID` | Apple team ID that owns both Developer ID identities |
| `ENCRYPTION_SECRET` | Secret used to encrypt the Match objects |
| `P12_PASSWORD` | Password for the private key archives |
| `APP_STORE_CONNECT_API_KEY_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY_KEY_ID` | Issuer and key IDs for an API key with access to Apple's notary service |
| `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64` | Keep `true` for the template's encoding |
| `APP_STORE_CONNECT_API_KEY_KEY` | Base64 of the **entire** `.p8` file, including the PEM header, footer and line breaks |

The fixture fetches certificates only. It needs one valid **Developer ID Application** identity to sign the executable and one **Developer ID Installer** identity to sign the package. Both need their private keys. For example, these encrypted S3 keys use the optimized layout. Replace `TEAM123456` with your team ID.

```text
TEAM123456/certs/Notary/developer_id_application.cer
TEAM123456/certs/Notary/developer_id_application.p12
TEAM123456/certs/Notary/developer_id_installer.cer
TEAM123456/certs/Notary/developer_id_installer.p12
```

The standalone tool needs no provisioning profile. The fixture generates a password for its temporary keychain. Run one signing job at a time per macOS account because the fixture temporarily changes the user keychain search list.

## Submit and verify the fixture

> Important: This command sends the signed package to Apple. Choose a numeric build number and a three-part version.

From `Fixtures/SPM/NotaryCLI`, run the following command once.

```bash
mise run notarize 2 1.0.0
```

The equivalent root task is `mise run notary-cli:pkg 2 1.0.0`. The fixture builds in a private directory, checks both identities, signs the universal executable and creates the installer. It restores the original keychain search list and removes the temporary keychain on exit.

Look for `Accepted` in the run's `app.log` and `Verified notarized installer and universal CLI` in the terminal. The final `Installer` line gives the absolute path under `.deploy/<version>-<build>-<unique-id>/exports/notary-hello.pkg`.

To repeat verification without another submission, use the printed path from a trusted fixture build.

```bash
mise run verify "/absolute/path/to/notary-hello.pkg"
```

The task checks the installer signature, stapled ticket and Gatekeeper assessment. It expands the package in a temporary directory, checks for both `arm64` and `x86_64`, verifies the executable signature and runs the extracted CLI. It expects `Hello, Executor!` and leaves the tool uninstalled.

## Package your own executable

Run Executor from the directory containing your `Package.swift`. Make both Developer ID identities available in the keychain search list and supply the four App Store Connect API variables above in the shell. The direct command uses existing identities and needs no S3 configuration.

Replace `my-tool` with the executable product name and `com.example.tools` with your identifier prefix. Executor appends the product name to the prefix. Choose a dedicated output parent because Executor cleans its `exports` subdirectory before building.

```bash
output="$(mktemp -d)"
executor deploy notarize spm 2 1.0.0 \
  --scheme my-tool \
  --bundle-id com.example.tools \
  --credentials-source apple-developer-token \
  --deploy-type pkg \
  --export-archive-path "$output"

pkg="$output/exports/my-tool.pkg"
pkgutil --check-signature "$pkg"
xcrun stapler validate "$pkg"
spctl --assess --type install "$pkg"
```

Executor builds both architectures by default. It uses separate SwiftPM scratch directories under `.build/executor-notary/` so that each binary remains available when `lipo` combines them. For a single architecture, add `--archs arm64` or `--archs x86_64` to the direct command. The sample fixture always checks for both. The installer targets `/usr/local/bin`.

## Troubleshoot a failed run

- **Missing identity** — Check the team ID, the `Notary` folder, both private keys and the archive password. An App Store distribution identity cannot replace a Developer ID identity.
- **Invalid PEM document** — With the base64 flag enabled, encode the complete key file once. Encoding only the text between the PEM markers loses the file structure.
- **Duplicate architectures** — Rebuild Executor from the current checkout and check whether `EXECUTOR_BIN` points to an older binary.
- **Submission or verification failure** — Check the first failed `[notarize-pkg]` step in `app.log`. If Apple already accepted the package and stapling succeeded, rerun verification on the existing installer.
