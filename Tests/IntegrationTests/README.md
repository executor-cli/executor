Integration suite: runs the built `executor` binary on copies of `Fixtures/`. See `Fixtures/README.md`.

```bash
mise run test-integration                                   # everything (macOS) / SPM suites (Linux)
EXECUTOR_INTEGRATION_SKIP_MACOS_DESTINATION=1 mise run test-integration   # no testmanagerd (sandbox, ssh)
```
