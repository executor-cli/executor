#  Deploy command line

## Overview

For the S3 setup, signing workflow and Makefile, see <doc:deploy-ios>.

This command line is used to deploy a project to the App Store.

It will:
- Set the build number
- Set the marketing version
- Archive the project into xcarchive file
- Export the archive into ipa or pkg file
- Upload the exported app to App Store Connect
- Create a new release on Sentry if the `--sentry-project-id` option is set
- Upload the dsyms to Sentry if the `--sentry-project-id` option is set

## Choose the uploader

By default, `executor deploy run` uploads directly with `altool`. Add `--validate` to check
the exported package first. A failed check stops the upload. Apple still checks submissions
during upload and processing, even when you skip the separate check.

| Options | Commands in order |
| --- | --- |
| None | `altool --upload-app` |
| `--validate` | `altool --validate-app`, then `altool --upload-app` |
| `--transporter itms` | `iTMSTransporter -m upload` |
| `--transporter itms --validate` | `altool --validate-app`, then `iTMSTransporter -m upload` |

Transporter’s `verify` mode requires an `.itmsp` package. Executor uses `altool` for
optional validation of exported IPA and PKG files with either uploader.

For `itms`, install [Apple’s standalone Transporter CLI](https://help.apple.com/itc/transporteruserguide/en.lproj/static.html)
on the build Mac. Executor checks `/usr/local/itms/bin/iTMSTransporter`. To use a custom
installation, set `ITMS_TRANSPORTER_PATH` to the absolute path of the executable.
This setting takes precedence over the standard location. Without either, Executor runs
`xcrun iTMSTransporter`, which may require the [Transporter app](https://apps.apple.com/app/id1450874784).

Both uploaders use
the same App Store Connect credentials. Executor makes the temporary key available in
`private_keys` for the duration of the Transporter command.

```bash
executor deploy run 42 1.0.0 --scheme CalculatorApp --platform iOS \
  --export-options-plist exports-option/ios/export_options.plist --transporter itms --validate
```

With the Calculator fixture configured, run these from `Fixtures/Xcode/Calculator`.
Each command submits a real build to TestFlight. Choose four unused build numbers.

```bash
mise run deploy:ios 41 1.0.0
EXECUTOR_VALIDATE=true mise run deploy:ios 42 1.0.0
EXECUTOR_TRANSPORTER=itms mise run deploy:ios 43 1.0.0
EXECUTOR_TRANSPORTER=itms EXECUTOR_VALIDATE=true mise run deploy:ios 44 1.0.0
```

## Retry transient validation failures

Use `--validate --validation-retries 3` for up to four validation attempts with either uploader.
Executor waits 1, 2 and 4 seconds before retrying. For larger counts, the delay doubles up
to 32 seconds. The default is zero retries. A positive count requires `--validate`.

Executor retries recognized timeouts, dropped connections and temporary service errors.
A generic validation failure or an App Store package rejection stops deployment.
Retries reuse the exported file, leave each request’s timeout unchanged and never repeat an upload.

## Deployment logs

Executor writes deployment progress and errors to the terminal and `app.log` in the working directory.
Use `--verbose` for step-by-step terminal output. Check the first failed step and any subsequent
credential cleanup error. The prefixes `[deploy]`, `[notarize-xcode]`, `[notarize-pkg]` and
`[package-zip]` identify the workflow.

When App Store validation fails, check `Failed App Store validation` in the terminal or `app.log`.
Executor reports the `altool` exit code and redacted stderr and stdout before cleanup. Long streams
are abbreviated with `[…]`. A failed validation stops the upload.

Sentry is optional. Omit `--sentry-project-id` to skip it entirely. If a project is specified
and `sentry-cli` is missing, Executor logs an informational message and continues.
An installed CLI that fails still reports an error. Check App Store Connect before retrying,
since release creation and dSYM upload happen after the application upload.

## macOS notarization

Use `executor deploy notarize xcode` for a macOS app or installer. For a Swift package installer,
follow <doc:deploy-notarize-spm> to set up signing, submit a package and verify the embedded executable.
Both wait for Apple's response and log the submission ID and status. Only `Accepted`
proceeds to stapling and ticket validation. The Swift package installer also runs
`spctl --assess`. The SPM `zip` option packages a signed executable without submitting it to Apple.

## Environment variables

- `FASTLANE_API_TOKEN_JSON`: Fastlane JSON used when there is no local `fastlane.json`.
- `SENTRY_ORGANIZATION`: The Sentry organization ID
- `SENTRY_AUTH_TOKEN`: The Sentry auth token

Example of `fastlane.json` file:

```json
{
  "key_id": "", // The key id of the apple api token available on the apple developer portal
  "issuer_id": "", // The issuer id of the apple api token available on the apple developer portal
  "key": "",
  "duration": 1200,
  "in_house": false
}
```

## Description

```bash
USAGE: executor deploy run [--transporter <transporter>] [--validate] [--validation-retries <count>] <build-number> <tag> --scheme <scheme> [--platform <platform>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--keychain <name>] [--sentry-project-id <sentry-project-id>] [--sentry-organization-id <sentry-organization-id>] [--sentry-auth-token <sentry-auth-token>] [--verbose]

ARGUMENTS:
  <build-number>          The build number to deploy. This value is used to display the version on the Apple Connect
  <tag>                   The marketing version to deploy. This value is used to display the version on the App Store.
                          This value can be the tag of the version.

THE SENTRY OPTIONS:
  --sentry-project-id <sentry-project-id>
                          Sentry project ID, if this value is empty, the sentry release will not be created.
  --sentry-organization-id <sentry-organization-id>
                          Sentry organization ID.
                          If this value is empty, the cli will check if the 'SENTRY_ORGANIZATION' environment variable
                          is available.
  --sentry-auth-token <sentry-auth-token>
                          Sentry auth token.
                          If this value is empty, the cli will check if the 'SENTRY_AUTH_TOKEN' environment variable
                          is available.

OPTIONS:
  --transporter <transporter>  Choose altool (default) or itms.
  --validate              Validate with altool before uploading.
  --validation-retries <count>  Additional attempts for transient validation failures (default 0).
  --scheme <scheme>       The scheme.
                          You can use this cli to know what is your scheme `xcodebuild -list -json`.
  --platform <platform>   The devices type, default is iOS.
                          You can chose between iOS, iPadOS, watchOS, tvOS, macOS. This option accept device array. (default: iOS)
  --archive-path <archive-path>
                          The archive path
  --export-archive-path <export-archive-path>
                          The export archive path
  --export-options-plist <export-options-plist>
                          The export options plist file
  --verbose               See some additional information
  -h, --help              Show help information.
```
