#!/usr/bin/env bash
# Called only for a live release after integration tests on main.
set -euo pipefail
next=$1
[[ "$GITHUB_REF" == refs/heads/main && "$(git rev-parse HEAD)" == "$GITHUB_SHA" ]]
[[ "$next" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
branch="chore/bump-$next"
existing=$(gh pr list --base main --head "$branch" --state open --json url --jq '.[0].url // empty')
if [[ -n "$existing" ]]; then
    echo "Review the existing release PR at $existing"
    exit 0
fi

git switch -c "$branch"
git add -- README.md CHANGELOG.md Sources/executor/Version/Version.swift
# Retry an interrupted PR creation only for the same changes on the same base.
remote_branch=$(git ls-remote origin "refs/heads/$branch")
if [[ -n "$remote_branch" ]]; then
    git fetch origin "refs/heads/$branch"
    [[ "$(git show -s --format=%P FETCH_HEAD)" == "$GITHUB_SHA" &&
       "$(git rev-parse 'FETCH_HEAD^{tree}')" == "$(git write-tree)" ]] ||
        { echo "$branch differs from the proposed bump. Review it before retrying." >&2; exit 1; }
else
    git -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
        commit -m "chore(release): prepare $next"
    git push origin "HEAD:refs/heads/$branch"
fi
gh pr create --base main --head "$branch" --title "chore(release): prepare $next" \
    --body "Review the version and changelog. After merging, run Release Binaries on main again with dry_run disabled."
