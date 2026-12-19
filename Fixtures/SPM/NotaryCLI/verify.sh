#!/usr/bin/env bash
set -euo pipefail
pkg="${1:?Pass the installer path}"
pkgutil --check-signature "$pkg"
xcrun stapler validate "$pkg"
spctl --assess --type install "$pkg"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
pkgutil --expand-full "$pkg" "$stage/expanded"
bin="$(find "$stage/expanded" -type f -path '*/Payload/notary-hello')"
[[ -n "$bin" && -x "$bin" ]]
archs="$(lipo -archs "$bin")"
echo "Packaged architectures: $archs"
for arch in arm64 x86_64; do
    [[ " $archs " == *" $arch "* ]] || { echo "Missing $arch" >&2; exit 1; }
done
codesign --verify --strict "$bin"
[[ "$("$bin" Executor)" == 'Hello, Executor!' ]]
echo "Verified notarized installer and universal CLI"
