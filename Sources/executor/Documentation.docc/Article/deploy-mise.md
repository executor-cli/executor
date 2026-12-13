# Deploy with mise

Set up reusable mise tasks for checking signing files, uploading an Xcode app to TestFlight, or notarizing a macOS app or SwiftPM installer.

## Add the example to your project

Start at the root of your app or Swift package on a Mac with mise and full Xcode installed. The [example directory](https://github.com/executor-cli/executor/tree/main/docs/examples/mise-deploy) contains the task definitions, a shared Bash script and a settings template. Set `example` to the directory in your local Executor checkout.

```bash
example=/path/to/executor/docs/examples/mise-deploy
mkdir -p scripts
cp -n "$example/scripts/executor-deploy.sh" scripts/
cp -n "$example/mise.toml" .
cat "$example/.gitignore" >> .gitignore
(umask 077 && cp -n "$example/.env.deploy.example" .env.deploy)
```

If you already have a `mise.toml`, the copy skips it. Merge the example's tool pin, environment file and task definitions into the existing configuration. Review the script and confirm that `.env.deploy` is ignored before entering secrets.

```bash
git check-ignore .env.deploy
mise trust mise.toml
mise install
mise tasks
mise run deploy:check
```

The check prints the Executor and Xcode versions, locates `notarytool` and checks command availability. It needs no credentials and never submits a build.

## Understand a mise task

The example pins Executor 1.0.0. The optional environment file supplies local settings. In CI you can omit the file and inject variables from your secret store.

```toml
[tools]
"github:executor-cli/executor" = "1.0.0"

[env]
_.file = { path = ".env.deploy", optional = true }

[tasks."deploy:ios"]
description = "Archive and upload an iOS build to App Store Connect"
usage = '''
arg "<build>"
arg "<version>"
'''
run = 'bash scripts/executor-deploy.sh deploy ios "$usage_build" "$usage_version"'
```

For `mise run deploy:ios 42 1.2.0`, mise sets `usage_build` to `42` and `usage_version` to `1.2.0`. The script validates those arguments, selects the iOS export settings and runs Match before deployment. To adapt the workflow, edit the settings first. Keep signing and cleanup in the same script so the exit trap runs even when a deployment fails.

## Configure Xcode signing

The Xcode tasks assume a shared scheme, one bundle ID and team, and Apple Generic Versioning for `agvtool`. Use a clean, disposable checkout because deployment updates the project version in place. For SwiftPM only, skip to **Configure Apple credentials**.

| Settings in `.env.deploy` | What to provide |
| --- | --- |
| `APP_ID`, `TEAM_ID`, `SCHEME` | Bundle ID, Apple team ID and shared Xcode scheme |
| `IOS_PLIST`, `MACOS_PLIST`, `NOTARY_PLIST` | Export options plist for each target you use. Choose local App Store Connect export for uploads and Developer ID export for direct distribution. |
| `AWS_BUCKET_NAME`, `AWS_REGION`, `AWS_S3_ENDPOINT` | S3 location of the encrypted Match collection |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` | Credentials to list the bucket and read signing objects |
| `ENCRYPTION_SECRET` | Secret that decrypts the Match objects |
| `P12_PASSWORD` | Password for the private key archives, needed for installation |

See <doc:deploy-ios> for the encrypted S3 layout. The example uses the optimized layout and selects `AppStore` for TestFlight or `Notary` for Developer ID distribution. Each target requires a compatible signing identity and profile.

Run the audit for your target before deploying. It fetches and decrypts files in a temporary directory, checks for a nonempty private key archive and profile, then removes the directory. It skips installation and upload. Review the selected files because the audit cannot prove that the private key and profile will sign the app.

```bash
mise run signing:audit ios
mise run signing:audit macos
mise run signing:audit notary
```

## Configure Apple credentials

All four deployment tasks select `--credentials-source apple-developer-token`. Supply these variables for the target Apple account.

- `APP_STORE_CONNECT_API_KEY_ISSUER_ID` and `APP_STORE_CONNECT_API_KEY_KEY_ID` identify the API key.
- Set `APP_STORE_CONNECT_API_KEY_IS_KEY_CONTENT_BASE64=true` and provide `APP_STORE_CONNECT_API_KEY_KEY` as base64 of the entire private `.p8` file, including its PEM header and footer.

Keep secrets out of the task definitions, arguments and build logs. Use masked CI variables on a protected macOS deployment job.

## Choose a deployment

> Important: Every command in this table sends a build to Apple. Run only the task for your intended destination. Replace the numeric build number and three-part marketing version with your own.

| Task | Result |
| --- | --- |
| `mise run deploy:ios 42 1.2.0` | Archive and upload an iOS build to App Store Connect for TestFlight processing |
| `mise run deploy:macos 42 1.2.0` | Archive and upload a Mac App Store build for TestFlight processing |
| `mise run deploy:notarize 42 1.2.0` | Submit a Developer ID macOS app, staple its ticket and create a ZIP for direct distribution |
| `mise run deploy:cli 42 1.2.0 arm64` | Build and submit a signed SwiftPM installer for Apple silicon |

For the CLI task, run from the directory containing `Package.swift`. Set `CLI_PRODUCT` to your executable product name and `CLI_BUNDLE_PREFIX` to your identifier prefix. Make both Developer ID Application and Developer ID Installer identities with private keys available in the keychain search list. This task skips S3 and Match. The example builds one architecture per run to avoid a shared SwiftPM output path in Executor 1.0.0. Choose `x86_64` for Intel.

## Check the result

- **TestFlight** — Check build processing in App Store Connect after upload. Each run prints a private output directory under `.executor-deploy/` containing the archive and export folders.
- **macOS app** — Look for an accepted submission in `app.log` and the versioned ZIP in the project root. Extract the ZIP and run `xcrun stapler validate` on the app.
- **SwiftPM installer** — Find `exports/<product>.pkg` under the printed output directory. Run `pkgutil --check-signature`, `xcrun stapler validate` and `spctl --assess --type install` on the package.

The Xcode tasks create a unique build keychain and random password. On exit, the script asks Executor to delete that keychain and restore the profiles. If cleanup fails, the script prints the retry command. Check the first failed step in `app.log` before rerunning a deployment.
