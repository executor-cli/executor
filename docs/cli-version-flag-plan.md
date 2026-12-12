# Switch Executor to `--version`

Planning branch `docs/cli-version-flag-plan` at base `7bf39fe`. This is a proposed change. The current CLI prints `0.30.1` for `executor version` and exits 64 for `executor --version`.

## Command contract

| Invocation | Expected result after migration |
| --- | --- |
| `executor --version` | Exit 0. Print only the release version and a newline on stdout. Leave stderr empty. |
| `executor --help` | List `--version` in options and remove the top-level `version` subcommand. |
| `executor version` and `executor version --verbose` | Exit nonzero. Migrate existing invocations to `executor --version`. |
| `executor deploy version --help` | Still show Xcode project version commands. |
| `executor swift test --version` | Check the existing SwiftPM forwarding behavior before and after the change. Preserve it where the wrapper passes arguments through. |

Use two ASCII hyphens. The proposed replacement removes the old command, which breaks scripts. Confirm that release policy before merging. A temporary hidden alias is an option if compatibility is required. Do not add a `-v` shortcut.

## Implementation sequence

1. **Start with the release test.** In `Tests/IntegrationTests/GeneralCommandsTests.swift`, change `versionIsTheReleasedVersion` to invoke `["--version"]`. Retain the semantic version check and exact comparison with `EXECUTOR_EXPECTED_VERSION` supplied by `.github/workflows/release-binaries.yml`. Check the newline before trimming. Verify stdout and stderr separately with the shell check below if the fixture helper merges streams. Add regression tests for help, the old spelling and nested project version commands.
2. **Use Swift ArgumentParser.** Set `version: ExecutorVersion.version` in the root `CommandConfiguration` in `Sources/executor/Executor.swift`. Remove `Version.self` from its subcommands. Remove the command struct, logger setup and unused imports in `Sources/executor/Version/Version.swift`. Keep the enum, file path and exact `static let version = "…"` assignment that `bumpversion.sh` rewrites. Avoid a second version string.
3. **Check nested parsing.** ArgumentParser checks the command stack for a configured version. Exercise forwarded options in a disposable project and check that nested help still works. Leave deploy and Sentry version operations unchanged.
4. **Update users and automation.** Update `CLAUDE.md` and `Sources/executor/Documentation.docc/Article/get-started.md`. Run `mise run generate_cli_reference` and review the generated changes in `cli-reference.md`. Check completion generation for bash, zsh and fish. Include the old and new spellings in the breaking-change notice. Migrate any remaining scripts, including archive test instructions when adopted.

## Verification in the future implementation worktree

Run this after the change. In release CI, keep using the packaged executable and the release tag as the independent expected value.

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

## Factory v2 handoff

**Proposed issue title** — Replace the root version command with `executor --version`

> Use ArgumentParser’s built-in version flag and the existing release-stamped constant. Print one version line with exit status zero and no diagnostics. Remove the top-level version command, document the breaking migration, preserve nested commands and SwiftPM forwarding, regenerate the CLI reference and cover the new contract in the packaged binary integration tests.

After approval to file, include the agreed compatibility decision in a separate issue labeled `factory`. Run `/factory run <issue-number>` from the main checkout. Factory creates its own implementation worktree from `origin/main`. Keep this plan independent of the archive and deployment work.
