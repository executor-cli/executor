#  Deploy command line

## Overview

This command line is used to deploy a project to the App Store.

It will:
- Increment the build number
- Increment the marketing version
- Archive the project into xcarchive file
- Export the archive into ipa or pkg file
- Upload the archive to the App Store using altool
- Create a new release on Sentry if the `--sentry-project-id` option is set
- Upload the dsyms to Sentry if the `--sentry-project-id` option is set

## Environment variables

- `FASTLANE_API_TOKEN_JSON`: The Fastlane API token or the apple api token, this will create a `fastlane.json` file in the current directory.
- `SENTRY_ORGANIZATION_ID`: The Sentry organization ID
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

If `FASTLANE_API_TOKEN_JSON` is not set, the cli will check if fastlane.json file is available in the current directory.

## Description

```bash
USAGE: executor deploy run <build-number> <tag> --scheme <scheme> [--platform <platform>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--sentry-project-id <sentry-project-id>] [--sentry-organization-id <sentry-organization-id>] [--sentry-auth-token <sentry-auth-token>] [--verbose]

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
