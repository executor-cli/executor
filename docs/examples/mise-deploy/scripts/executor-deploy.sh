#!/usr/bin/env bash
set -euo pipefail
umask 077

action=${1:?Expected audit or deploy}
target=${2:?Expected a deployment target}
build=${3:-}
version=${4:-}

require_settings() {
    local key
    for key in "$@"; do
        [[ -n "${!key:-}" ]] || { echo "Missing setting: $key" >&2; exit 1; }
    done
}

type=AppStore
case "$target" in
    ios) platform=iOS; plist=${IOS_PLIST:-} ;;
    macos) platform=macOS; plist=${MACOS_PLIST:-} ;;
    notary) platform=macOS; type=Notary; plist=${NOTARY_PLIST:-} ;;
    cli)
        require_settings CLI_PRODUCT CLI_BUNDLE_PREFIX
        [[ -f Package.swift ]] || { echo "Run from the Swift package root" >&2; exit 1; }
        arch=${5:-}
        [[ "$arch" == arm64 || "$arch" == x86_64 ]] || exit 1
        ;;
    *) echo "Unknown deployment target" >&2; exit 1 ;;
esac

if [[ "$target" != cli ]]; then
    require_settings APP_ID TEAM_ID AWS_BUCKET_NAME AWS_REGION AWS_S3_ENDPOINT \
        AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY ENCRYPTION_SECRET
fi

if [[ "$action" == deploy ]]; then
    [[ "$build" =~ ^[0-9]+$ && "$version" =~ ^[0-9]+(\.[0-9]+){2}$ ]] || {
        echo "Expected a numeric build and a version like 1.2.0" >&2; exit 1
    }
    require_settings APP_STORE_CONNECT_API_KEY_ISSUER_ID APP_STORE_CONNECT_API_KEY_KEY_ID \
        APP_STORE_CONNECT_API_KEY_KEY
    if [[ "$target" != cli ]]; then
        require_settings SCHEME P12_PASSWORD
        [[ -s "$plist" ]] || { echo "Check the export plist for $target" >&2; exit 1; }
        plutil -lint "$plist"
    fi
elif [[ "$action" != audit || "$target" == cli ]]; then
    exit 1
fi

keychain=
assets="$(mktemp -d)"
cleanup() {
    local status=$?
    trap - EXIT INT TERM
    if [[ -n "$keychain" && -f "$HOME/Library/Keychains/$keychain.keychain-db" ]]; then
        executor security keychain delete "$keychain" || {
            echo "Cleanup failed. Retry executor security keychain delete $keychain" >&2
            status=1
        }
    fi
    rm -rf "$assets" || status=1
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if [[ "$target" != cli ]]; then
    match=(security match install remote-storage "$APP_ID" --team-id "$TEAM_ID"
           --system-type optimized --type "$type" --platform "$platform" --directory "$assets")
    if [[ "$action" == audit ]]; then
        executor "${match[@]}" --dry-run
        if [[ "$platform" == iOS ]]; then suffix=mobileprovision; else suffix=provisionprofile; fi
        for pattern in '*.p12' "*.$suffix"; do
            if [[ -z "$(find "$assets" -type f -name "$pattern" -size +0c -print -quit)" ]]; then
                echo "No matching $pattern fetched for $target" >&2
                exit 1
            fi
        done
        exit 0
    fi
    keychain="executor-mise-$(uuidgen)"
    KEYCHAIN_PASSWORD="$(uuidgen)"
    export KEYCHAIN_PASSWORD
    executor "${match[@]}" --keychain "$keychain"
fi

# Keep Match secrets out of the archive and upload processes.
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY ENCRYPTION_SECRET P12_PASSWORD KEY_PASSWORD
mkdir -p .executor-deploy
out="$(mktemp -d "$PWD/.executor-deploy/$target.XXXXXXXX")"
echo "Deployment directory: $out"
common=("$build" "$version" --credentials-source apple-developer-token)
# Installed binaries must be readable by other users. The output parent stays private.
umask 022
if [[ "$target" == cli ]]; then
    executor deploy notarize spm "${common[@]}" --scheme "$CLI_PRODUCT" \
        --bundle-id "$CLI_BUNDLE_PREFIX" --deploy-type pkg --export-archive-path "$out" --archs "$arch"
else
    common+=(--scheme "$SCHEME" --platform "$platform" --export-options-plist "$plist"
             --archive-path "$out/archive" --export-archive-path "$out/export")
    if [[ "$target" == notary ]]; then
        executor deploy notarize xcode "${common[@]}"
    else
        executor deploy run "${common[@]}" --keychain "$keychain"
    fi
fi
