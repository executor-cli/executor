#!/usr/bin/env bash
# Called only for a live release after integration tests on main.
set -euo pipefail
preview=$1
[[ "$GITHUB_REF" == refs/heads/main && "$(git rev-parse HEAD)" == "$GITHUB_SHA" ]]
if [[ "$(head -1 "$preview")" == '⚠️ No commits to create a release' ||
      "$(sed -n '2p' "$preview")" == '⚠️ No change happened to create a release' ]]; then
    echo "No releasable commits."
    exit 0
fi

# Read the fixed header of the pinned CLI's preview, never fields in commit messages.
next=$(sed -n '2s/^Next release: //p' "$preview")
[[ "$next" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ &&
   "$(head -1 "$preview")" == "git commit ref: $GITHUB_SHA" &&
   "$(sed -n '5p' "$preview")" == "# [$next]("* &&
   "$(tail -1 "$preview")" == "new commit tag: chore(release): $next [skip ci]" ]] ||
    { echo "Unexpected release preview. Check the pinned CLI output." >&2; exit 1; }

: "${GH_TOKEN:?Set RELEASE_TOKEN to push release branches and publish releases}"
gh auth setup-git
[[ "$(git ls-remote origin refs/heads/main | cut -f1)" == "$GITHUB_SHA" ]] ||
    { echo "main moved during testing. Dispatch again." >&2; exit 1; }

version_file=Sources/executor/Version/Version.swift
current=$(sed -n 's/^ *static let version = "\([^"]*\)"/\1/p' "$version_file")
if [[ "$current" == "$next" ]]; then
    [[ "$(head -1 CHANGELOG.md)" == "# [$next]("* ]] || { echo "Changelog version mismatch." >&2; exit 1; }
    if git show-ref --verify --quiet "refs/tags/$next"; then
        echo "Tag $next already exists. Use package_existing to rebuild a published release." >&2
        exit 1
    fi
    # Publish reviewed release notes from the tested tree.
    awk 'NR > 1 && /^# / {exit} NR > 1 {print}' CHANGELOG.md > "$preview.notes"
    grep -q '[^[:space:]]' "$preview.notes"
    gh release create "$next" --target "$GITHUB_SHA" --title "$next" --notes-file "$preview.notes"
    echo "tag=$next" >> "$GITHUB_OUTPUT"
    exit 0
fi

previous=$(git describe --tags --abbrev=0 --match '[0-9]*.[0-9]*.[0-9]*')
[[ "$previous" == "$current" ]] || { echo "Unpublished version $current differs from $next." >&2; exit 1; }
branch="chore/bump-$next"
existing=$(gh pr list --base main --head "$branch" --state open --json url --jq '.[0].url // empty')
if [[ -n "$existing" ]]; then
    echo "Review the existing release PR at $existing"
    exit 0
fi

git switch -c "$branch"
bash bumpversion.sh "$current" "$next" release
sed -n '5,$ { $!p; }' "$preview" > CHANGELOG.md.next
cat CHANGELOG.md >> CHANGELOG.md.next
mv CHANGELOG.md.next CHANGELOG.md
git add -- README.md CHANGELOG.md "$version_file"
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
