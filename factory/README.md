# Executor factory

Label a GitHub issue `factory` to queue it. From the repository root, ask
Codex to run the factory skill for that issue or use
`/factory-v2:factory run 42` in Claude Code (replace 42 with the issue number).
Run `factory/bin/job queue` to inspect the queue without starting a job.

The tools need Python 3.10+, Git, an authenticated GitHub CLI and the tools
in `mise.toml`. Run `bash factory/checks.sh` to reproduce the gate locally.
Jobs use separate worktrees and pause for approval at each checkpoint.
GitHub already enforces squash merges and linear history on `main`.

This directory contains the factory-v2 1.2.1 scaffold under [GPL-3.0](LICENSE).
On 2026-12-12, the issue areas and checks were adapted for Executor.
