#  Swift Export Executable command

This command will export a `tar.gz` that contain the executable cli with its requirements

## Description

```bash
OVERVIEW: Create a new executable for the spm cli

USAGE: executor swift export executable <tag> [--bundle-id <bundle-id>] --scheme <scheme> [--export-archive-path <export-archive-path>] [--enable-clining] [--archs <archs> ...] [--platform <platform>] [--verbose]

ARGUMENTS:
  <tag>                   The marketing version to deploy. This value is used to display the version on the App Store.
                          This value can be the tag of the version.

THE SPM OPTIONS:
  --scheme <scheme>       The scheme.
                          You can use this cli to know what is your scheme `xcodebuild -list -json`.
  --export-archive-path <export-archive-path>
                          The export archive path
  --enable-clining        The enableClining
  --archs <archs>         The destination arch option. The default value is "arm64" and "x86_64", all the arch use 64 bites (values: arm64, x86_64; default: arm64, x86_64)
  --platform <platform>   The platform type, darwin or linux.
                          The default value depend on which platform you will run the command. (values: darwin, linux; default: darwin)

OPTIONS:
  --bundle-id <bundle-id> The bundle id of the executable. Example fr.intech-consulting
                          Do not put the scheme, it will be added automatically  (default: fr.intech-consulting)
  --verbose               See some additional information
  -h, --help              Show help information.
```

## Debug on macOS

To use docker to debug on macos use this command line to enter inside the docker image

```bash
docker run --rm --privileged --interactive --tty --network=host --env GITLAB_GIT_CLONE_TOKEN_READ=$GITLAB_GIT_CLONE_TOKEN_READ --volume "$(pwd):/build" --workdir "/build" swift:6.1 bash
```

## Example running command on local

```bash
$(swift build --show-bin-path)/executor swift export executable 0.18.0 --scheme "executor" --export-archive-path . --archs arm64 --bundle-id "fr.intech-consulting" --verbose
$(swift build --show-bin-path)/executor swift export executable 0.18.0 --scheme "executor" --export-archive-path . --archs x86_64 --bundle-id "fr.intech-consulting" --verbose
```
