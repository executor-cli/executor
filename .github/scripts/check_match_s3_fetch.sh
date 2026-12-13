#!/usr/bin/env bash
#
# check_match_s3_fetch.sh — manual pre-release verification for
# `executor security match install remote-storage <bundle>` against AWS S3.
#
# Spawns three independent scenarios — iOS only, macOS only, and combined
# iOS+macOS — each into its own throwaway keychain. Each scenario asserts:
#   * install exited 0
#   * at least one codesigning identity ended up in that scenario's keychain
#     (cross-checked via `executor security keychain list-certs` and `/usr/bin/security`)
#   * at least one profile UUID was newly installed under
#     ~/Library/Developer/Xcode/UserData/Provisioning Profiles
#
# Cleanup (per-scenario + EXIT trap):
#   * each scenario's throwaway keychain is deleted before the next runs
#   * profiles newly installed during a scenario are removed before the next runs
#   * the default keychain is always restored to login on EXIT
#   * any leftover `executor-smoke-s3-fetch-*.keychain-db` is swept on EXIT
#
# Required env vars (sourced from .envrc if present):
#   AWS_S3_ENDPOINT, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY,
#   AWS_BUCKET_NAME, ENCRYPTION_SECRET, P12_PASSWORD
#
# Usage:
#   ./.github/scripts/check_match_s3_fetch.sh \
#       [--bundle-id <id>] [--type <AppStore|Development|Notary>] \
#       [--skip-build] [--keep-keychain]
#
# With --keep-keychain, every scenario's throwaway keychain file is left on
# disk for post-mortem inspection (and is removed from the user search list so
# it doesn't shadow login). Profile cleanup still runs.

set -euo pipefail

# Local-only names so that sourcing .envrc cannot overwrite the script's inputs
# (some .envrc setups export $BUNDLE_ID for other tools).
SMOKE_BUNDLE_ID="markpages"
SMOKE_TYPE="Development"
SKIP_BUILD=0
KEEP_KEYCHAIN=0

usage() {
    sed -n '2,33p' "$0"
    exit 64
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --bundle-id)     SMOKE_BUNDLE_ID="${2:-}"; shift 2 ;;
        --type)          SMOKE_TYPE="${2:-}"; shift 2 ;;
        --skip-build)    SKIP_BUILD=1; shift ;;
        --keep-keychain) KEEP_KEYCHAIN=1; shift ;;
        -h|--help)       usage ;;
        *) echo "Unknown argument: $1" >&2; usage ;;
    esac
done

# Track every throwaway keychain we create so the end-of-run summary can print
# their paths when --keep-keychain is in effect.
declare -a CREATED_KEYCHAINS=()

REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$REPO_ROOT"

# Load .envrc with auto-export so the AWS_* and ENCRYPTION_SECRET vars are
# available even when the script is run outside a direnv-loaded shell.
if [[ -f .envrc ]]; then
    set +u
    set -a
    # shellcheck disable=SC1091
    source .envrc
    set +a
    set -u
fi

REQUIRED=(
    AWS_S3_ENDPOINT
    AWS_ACCESS_KEY_ID
    AWS_SECRET_ACCESS_KEY
    AWS_BUCKET_NAME
    ENCRYPTION_SECRET
    P12_PASSWORD
)

MISSING=()
for var in "${REQUIRED[@]}"; do
    if [[ -z "${!var:-}" ]]; then
        MISSING+=("$var")
    fi
done

if [[ ${#MISSING[@]} -gt 0 ]]; then
    echo "MISSING ENV: ${MISSING[*]}" >&2
    echo "Set them in .envrc or export them before running this script." >&2
    exit 2
fi

BINARY=".build/debug/executor"
KEYCHAIN_PASSWORD="${KEY_PASSWORD:-$(uuidgen)}"
WORKDIR="$REPO_ROOT/.match-s3-fetch-output"
# Match executor's installProfiles destination — `AbsolutePath.xcodeProfilesDirectory`
# in KeychainServicesDefault.swift. This is the Xcode 16+ default location;
# the legacy `~/Library/MobileDevice/Provisioning Profiles` is not used by this CLI.
PROFILES_DIR="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
PROFILES_BEFORE_GLOBAL="$WORKDIR/profiles_before_global.txt"

# Each scenario is "label:platform-list" — platform-list is comma-separated and
# fans out to one `--platform` flag per entry. iOS-only exercises `.mobileprovision`,
# macOS-only exercises `.provisionprofile`, and the combined run exercises both
# formats coming back in one install pass.
SCENARIOS=(
    "iOS:iOS"
    "macOS:macOS"
    "iOS+macOS:iOS,macOS"
)

cleanup() {
    local exit_code=$?
    set +e
    echo
    echo "→ Cleanup: restoring default keychain and pruning leftovers..."

    # Restore the user's default keychain to login before deleting the throwaway,
    # otherwise the system briefly has no default keychain which can interfere
    # with subsequent codesigning operations in the same shell.
    /usr/bin/security default-keychain -d user -s "$HOME/Library/Keychains/login.keychain-db" \
        >/dev/null 2>&1

    # Scrub the user search list of any leftover `executor-smoke-s3-fetch-*` entries
    # added by this or a prior failed run, then re-set the canonical list (minus the
    # smoke entries) as the user-domain search list. If filtering leaves zero entries
    # (a prior run can replace the entire list with only smoke keychains), we still
    # need to call `-s` with at least the login keychain — otherwise the script exits
    # leaving the search list polluted.
    mapfile -t SEARCH_LIST < <(
        /usr/bin/security list-keychains -d user 2>/dev/null \
            | sed -E 's/^[[:space:]]*"?//; s/"[[:space:]]*$//' \
            | grep -v 'executor-smoke-s3-fetch-' \
            || true
    )
    if [[ ${#SEARCH_LIST[@]} -eq 0 ]]; then
        SEARCH_LIST=("$HOME/Library/Keychains/login.keychain-db")
    fi
    /usr/bin/security list-keychains -d user -s "${SEARCH_LIST[@]}" >/dev/null 2>&1

    # Sweep every throwaway .keychain-db file we might have created — unless
    # --keep-keychain was passed, in which case we leave the files alone for
    # post-mortem inspection. `executor security keychain create` resolves an
    # unqualified name to `$PWD/<name>.keychain-db`; we also probe
    # `~/Library/Keychains/` in case that resolution moves later.
    if [[ "$KEEP_KEYCHAIN" -eq 0 ]]; then
        shopt -s nullglob
        for path in \
            "$REPO_ROOT"/executor-smoke-s3-fetch-*.keychain-db \
            "$HOME/Library/Keychains"/executor-smoke-s3-fetch-*.keychain-db; do
            [[ -f "$path" ]] || continue
            /usr/bin/security delete-keychain "$path" >/dev/null 2>&1
            rm -f "$path"
        done
        shopt -u nullglob
    else
        echo "  --keep-keychain: leaving throwaway .keychain-db files in place"
        for kc in "${CREATED_KEYCHAINS[@]}"; do
            echo "    $kc"
        done
    fi

    # Remove every profile added by this script run (in PROFILES_DIR now but
    # absent at the start of the script) — covers anything the per-scenario
    # cleanup couldn't reach (e.g. crash mid-scenario).
    if [[ -f "$PROFILES_BEFORE_GLOBAL" ]]; then
        if [[ -d "$PROFILES_DIR" ]]; then
            mapfile -t NEW_PROFILES < <(
                ls -1 "$PROFILES_DIR" 2>/dev/null \
                    | sort \
                    | comm -23 - <(sort "$PROFILES_BEFORE_GLOBAL")
            )
            for profile in "${NEW_PROFILES[@]}"; do
                [[ -n "$profile" ]] || continue
                rm -f "$PROFILES_DIR/$profile" \
                    && echo "  removed $profile" \
                    || echo "  WARN: could not remove $profile" >&2
            done
        fi
    fi

    rm -rf "$WORKDIR"
    exit $exit_code
}
trap cleanup EXIT

if [[ "$SKIP_BUILD" -eq 0 ]]; then
    echo "→ Building executor (debug)..."
    swift build
fi

if [[ ! -x "$BINARY" ]]; then
    echo "FAIL: executor binary not found at $BINARY" >&2
    exit 1
fi

rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"
mkdir -p "$PROFILES_DIR"

# Sweep any leftover match-installed profiles from a prior failed/--keep-keychain
# run. They follow the `match_*` naming convention (fastlane match's prefix);
# the user's own Xcode-installed profiles use UUID filenames so this is safe.
# Without this, a leftover `match_*.mobileprovision` makes the iOS scenario's
# "new profiles" diff falsely return 0 (executor removes-then-recopies the same
# filename and the before/after snapshots look identical).
shopt -s nullglob
for stale in "$PROFILES_DIR"/match_*.mobileprovision "$PROFILES_DIR"/match_*.provisionprofile; do
    [[ -f "$stale" ]] && rm -f "$stale"
done
shopt -u nullglob

# Snapshot the profiles dir BEFORE the run so the EXIT trap knows what's pre-existing.
ls -1 "$PROFILES_DIR" 2>/dev/null | sort > "$PROFILES_BEFORE_GLOBAL" || true

declare -i SCEN_FAILURES=0
declare -a RESULTS

run_scenario() {
    local label="$1"
    local platforms_csv="$2"

    local platform_args=()
    IFS=',' read -ra parts <<< "$platforms_csv"
    for p in "${parts[@]}"; do
        platform_args+=(--platform "$p")
    done

    local keychain_name keychain_file scenario_dir install_log list_certs_log
    keychain_name="executor-smoke-s3-fetch-$(uuidgen | tr A-Z a-z | cut -c1-8)"
    keychain_file="$REPO_ROOT/$keychain_name.keychain-db"
    CREATED_KEYCHAINS+=("$keychain_file")
    scenario_dir="$WORKDIR/$label"
    mkdir -p "$scenario_dir"
    install_log="$scenario_dir/install.log"
    list_certs_log="$scenario_dir/list-certs.log"
    local profiles_before_scen="$scenario_dir/profiles_before.txt"
    local profiles_after_scen="$scenario_dir/profiles_after.txt"

    echo
    echo "==================================================================="
    echo "Scenario: $label  (platforms=$platforms_csv)"
    echo "  keychain: $keychain_name"
    echo "==================================================================="

    # Per-scenario snapshot — diff against this, not the global one, so each
    # scenario's "new profiles" assertion measures only its own install.
    ls -1 "$PROFILES_DIR" 2>/dev/null | sort > "$profiles_before_scen" || true

    local executor_cmd=(
        "$BINARY" security match install remote-storage "$SMOKE_BUNDLE_ID"
        --type "$SMOKE_TYPE"
        "${platform_args[@]}"
        --directory "$scenario_dir/fetched"
        --keychain "$keychain_name"
        --keychain-password "$KEYCHAIN_PASSWORD"
        --p12-password "$P12_PASSWORD"
        --verbose
    )

    printf '> '
    printf '%q ' "${executor_cmd[@]}"
    printf '\n'

    set +e
    "${executor_cmd[@]}" >"$install_log" 2>&1
    local exit_code=$?
    set -e

    ls -1 "$PROFILES_DIR" 2>/dev/null | sort > "$profiles_after_scen" || true

    local reasons=()

    if [[ $exit_code -ne 0 ]]; then
        reasons+=("install exited non-zero: $exit_code")
    fi

    # Use `executor security keychain list-certs` to assert the throwaway keychain
    # now contains at least one identity. The output has two sections: "Matching
    # identities (N identities)" lists every codesigning cert (including ones whose
    # partition gate isn't open yet) and "Valid identities only (M identities)" lists
    # only those usable by codesign right now. We assert on Matching because partition
    # state is set after import and may not be query-stable across both .p12s on macOS;
    # presence of a Matching identity is the import-success signal we actually need.
    set +e
    "$BINARY" security keychain list-certs "$keychain_name" \
        --keychain-password "$KEYCHAIN_PASSWORD" \
        >"$list_certs_log" 2>&1
    local list_exit=$?
    set -e

    if [[ $list_exit -ne 0 ]]; then
        reasons+=("list-certs exited non-zero: $list_exit")
    elif ! grep -qE '^Matching identities \([1-9][0-9]* identit' "$list_certs_log"; then
        reasons+=("throwaway keychain has 0 matching identities after install")
    fi

    # Cross-check with /usr/bin/security so the assertion does not depend solely
    # on executor's own parser. Unlock first — the keychain's auto-relock timeout
    # may have fired between install completion and this assertion. We intentionally
    # drop `-v` (validate-only): on macOS/iOS+macOS the set-key-partition-list step
    # may not have fully settled by the time we query, which would return 0 *valid*
    # identities even though the certs and private keys are present. `find-identity
    # -p codesigning` without `-v` lists every codesigning identity regardless of
    # partition state — that matches what we actually care about (import success).
    /usr/bin/security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$keychain_file" >/dev/null 2>&1 || true
    if ! /usr/bin/security find-identity -p codesigning "$keychain_file" \
            2>/dev/null | grep -qE '[1-9][0-9]* identit'; then
        reasons+=("/usr/bin/security find-identity reports 0 identities in $keychain_name")
    fi

    local new_profile_count
    new_profile_count="$(comm -13 "$profiles_before_scen" "$profiles_after_scen" | grep -c . || true)"
    if [[ "$new_profile_count" -lt 1 ]]; then
        reasons+=("no new profiles installed under $PROFILES_DIR")
    fi

    if [[ ${#reasons[@]} -eq 0 ]]; then
        echo "  PASS  (new profiles: $new_profile_count)"
        RESULTS+=("$label: PASS (new profiles: $new_profile_count)")
    else
        echo "  FAIL"
        for r in "${reasons[@]}"; do
            echo "  - $r"
        done
        echo "  --- install log ($install_log) ---"
        sed 's/^/  /' "$install_log" || true
        echo "  ----------------------------------"
        RESULTS+=("$label: FAIL — ${reasons[*]}")
        SCEN_FAILURES+=1
    fi

    # Per-scenario cleanup: delete this scenario's keychain and the profiles it
    # installed so the next scenario starts from a clean baseline (otherwise
    # the iOS+macOS scenario's "new profiles" diff would be confounded by the
    # iOS scenario's leftovers). With --keep-keychain we skip the keychain
    # deletion so the file is available for post-mortem analysis.
    if [[ "$KEEP_KEYCHAIN" -eq 0 ]]; then
        "$BINARY" security keychain delete "$keychain_name" >/dev/null 2>&1 || true
        if [[ -f "$keychain_file" ]]; then
            /usr/bin/security delete-keychain "$keychain_file" >/dev/null 2>&1
            rm -f "$keychain_file"
        fi
    fi

    mapfile -t new_this_scen < <(
        comm -13 "$profiles_before_scen" "$profiles_after_scen"
    )
    for p in "${new_this_scen[@]}"; do
        [[ -n "$p" ]] || continue
        rm -f "$PROFILES_DIR/$p"
    done

    /usr/bin/security default-keychain -d user -s "$HOME/Library/Keychains/login.keychain-db" \
        >/dev/null 2>&1
}

for scen in "${SCENARIOS[@]}"; do
    label="${scen%%:*}"
    platforms_csv="${scen#*:}"
    run_scenario "$label" "$platforms_csv"
done

echo
echo "==================================================================="
echo "Summary"
echo "==================================================================="
for line in "${RESULTS[@]}"; do
    echo "  - $line"
done

if [[ "$KEEP_KEYCHAIN" -eq 1 ]]; then
    echo
    echo "Kept keychains (for analysis):"
    for kc in "${CREATED_KEYCHAINS[@]}"; do
        echo "  - $kc"
    done
    echo
    echo "Inspect with:"
    echo "  /usr/bin/security unlock-keychain -p '$KEYCHAIN_PASSWORD' <keychain-file>"
    echo "  /usr/bin/security find-identity -v -p codesigning <keychain-file>"
    echo "  /usr/bin/security dump-keychain <keychain-file>"
fi

if [[ $SCEN_FAILURES -gt 0 ]]; then
    echo
    echo "RESULT: FAIL ($SCEN_FAILURES scenario(s) failed)"
    exit 1
fi

echo
echo "RESULT: PASS (all scenarios)"
