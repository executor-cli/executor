#  Deploy command line

## Overview

For the S3 setup, signing workflow and Makefile, see <doc:deploy-ios>.

This command line is used to deploy a project to the App Store.

It will:
- Set the build number
- Set the marketing version
- Archive the project into xcarchive file
- Export the archive into ipa or pkg file
- Upload the archive to the App Store using altool
- Create a new release on Sentry if the `--sentry-project-id` option is set
- Upload the dsyms to Sentry if the `--sentry-project-id` option is set

## Deployment logs

Executor writes deployment progress and errors to the terminal and `app.log` in the working directory.
Use `--verbose` for step-by-step terminal output. Check the first failed step and any subsequent
credential cleanup error. The prefixes `[deploy]`, `[notarize-xcode]`, `[notarize-pkg]` and
`[package-zip]` identify the workflow.

Sentry is optional. Omit `--sentry-project-id` to skip it entirely. If a project is specified
and `sentry-cli` is missing, Executor logs an informational message and continues.
An installed CLI that fails still reports an error. Check App Store Connect before retrying,
since release creation and dSYM upload happen after the application upload.

### Diagnose an App Store validation failure

If export succeeds and validation fails, look for `Failed App Store validation` in the terminal or
`app.log`. Executor reports the `altool` exit status and labels each nonempty output stream.
For example, a failed validation can produce this diagnostic even without `--verbose`.

```text
[deploy] Failed App Store validation of Example.ipa — altool exit 65
stderr: ERROR ITMS-90000: Example rejection
stdout: Failed to validate package.
```

The example code and message are illustrative. Look for Apple's actual error before the credential
and keychain cleanup messages. A failed validation stops the upload. Executor redacts credentials
before displaying output and marks truncated excerpts. If the tool returns no diagnostic text,
the log still includes its exit status. Elapsed time alone cannot establish a timeout.

## macOS notarization

Use `executor deploy notarize xcode` for a macOS app or installer. Use
`executor deploy notarize spm --deploy-type pkg` for a Swift package installer.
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
USAGE: executor deploy run <build-number> <tag> --scheme <scheme> [--platform <platform>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--keychain <name>] [--sentry-project-id <sentry-project-id>] [--sentry-organization-id <sentry-organization-id>] [--sentry-auth-token <sentry-auth-token>] [--verbose]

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
