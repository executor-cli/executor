#  Deploy Notarize Xcode

Notarize an application that was build with xcode

## Overview

```bash
OVERVIEW: Notarize using xcode

USAGE: executor deploy notarize xcode <build-number> <tag> --scheme <scheme> [--platform <platform>] [--archive-path <archive-path>] [--export-archive-path <export-archive-path>] [--export-options-plist <export-options-plist>] [--sentry-project-id <sentry-project-id>] [--sentry-organization-id <sentry-organization-id>] [--sentry-auth-token <sentry-auth-token>] [--enable-clining] [--verbose]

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
  --enable-clining        The enableClining
  --verbose               See some additional information
  -h, --help              Show help information.
```

