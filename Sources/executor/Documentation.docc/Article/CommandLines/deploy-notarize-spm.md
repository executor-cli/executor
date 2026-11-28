#  Deploy notarize spm command


## Overview

```bash
OVERVIEW: Notarize using xcode

USAGE: executor deploy notarize spm <build-number> <tag> [--bundle-id <bundle-id>] --scheme <scheme> [--export-archive-path <export-archive-path>] [--enable-clining] [--verbose] [--archs <archs> ...] [--deploy-type <deploy-type>]

ARGUMENTS:
  <build-number>          The build number to deploy. This value is used to display the version on the Apple Connect
  <tag>                   The marketing version to deploy. This value is used to display the version on the App Store.
                          This value can be the tag of the version.

THE SPM OPTIONS:
  --scheme <scheme>       The scheme.
                          You can use this cli to know what is your scheme `xcodebuild -list -json`.
  --export-archive-path <export-archive-path>
                          The export archive path
  --enable-clining        The enableClining
  --verbose               See some additional information
  --archs <archs>         The destination arch option. The default value is "arm" and "x86", all the arch use 64 bites (values: arm64, x86_64; default: arm64, x86_64)

OPTIONS:
  --bundle-id <bundle-id> The bundle id of the executable. Example fr.intech-consulting
                          Do not put the scheme, it will be added automatically  (default: fr.intech-consulting)
  --deploy-type <deploy-type>
                          The deployment type. The default value is: pkg it's only working on macOS.
                          But you can use zip type that need to work on macOS and linux. (default: pkg)
  -h, --help              Show help information.
```
