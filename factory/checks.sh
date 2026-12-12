#!/usr/bin/env bash
# The gate runs in the job's worktree. Use the read-only lint tasks because
# the aggregate lint task formats files in place.
set -euo pipefail

mise run check_code
mise run check_documentation
mise exec -- swift build
mise run test
