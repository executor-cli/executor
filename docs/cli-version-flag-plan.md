# Switch Executor to `--version`

The top-level `version` command has been removed. Change scripts to use `executor --version` before upgrading. No compatibility alias is provided.

## Command contract

| Invocation | Expected result after migration |
| --- | --- |
| `executor --version` | Exit 0. Print only the release version and a newline on stdout. Leave stderr empty. |
| `executor --help` | List `--version` in options and remove the top-level `version` subcommand. |
| `executor version` and `executor version --verbose` | Exit nonzero. Migrate existing invocations to `executor --version`. |
| `executor deploy version --help` | Still show Xcode project version commands. |
| `executor swift test --version` | Print the Swift Package Manager version. |

## Release checks

The root ArgumentParser configuration reads `ExecutorVersion.version`. Keep the constant in `Sources/executor/Version/Version.swift` so `.github/scripts/bumpversion.sh` can stamp the binary. The release workflow checks the packaged executable against the release tag via `EXECUTOR_EXPECTED_VERSION`. Run the following checks locally from the repository root.

```bash
set -euo pipefail
swift test
swift build -c release --product executor
export EXECUTOR_BIN="$PWD/.build/release/executor"
expected=$(sed -n 's/.*static let version = "\([^"]*\)".*/\1/p' Sources/executor/Version/Version.swift)
test -n "$expected"
tmp=$(mktemp -d)
"$EXECUTOR_BIN" --version >"$tmp/out" 2>"$tmp/err"
printf '%s\n' "$expected" | diff -u - "$tmp/out"
test ! -s "$tmp/err"
if "$EXECUTOR_BIN" version; then exit 1; fi
"$EXECUTOR_BIN" deploy version --help
EXECUTOR_EXPECTED_VERSION="$expected" EXECUTOR_INTEGRATION_TESTS=1 \
  swift test --skip-build --no-parallel --filter GeneralCommandsTests
mise run test-integration
git diff --check
```

Check that the version, completion and recursive help tests ran without skips. Repeat the packaged binary check on macOS and Linux before release.
