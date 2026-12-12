#!/usr/bin/env bash
set -euo pipefail
umask 077

executor="$PWD/$1"
build=$2
version=$3
: "${CALCULATOR_NOTARY_PROFILE:?Set the Developer ID provisioning profile name in .env}"
if [[ ! "$build" =~ ^[0-9]+$ || ! "$version" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]]; then
    echo "Expected a numeric build and marketing version, e.g. 2 1.0.0" >&2
    exit 1
fi
[[ -x "$executor" ]] || { echo "Run mise run build at the repository root first" >&2; exit 1; }

mkdir -p .deploy
stage=$(mktemp -d "$PWD/.deploy/pkg.XXXXXXXX")
echo "Package directory: $stage"
cp -R project.yml deploy.yml notary.yml CalculatorApp CalculatorKit CalculatorKitTests DeployAssets.xcassets "$stage/"
(cd "$stage" && xcodegen generate --spec notary.yml)

keychain="executor-calculator-$(uuidgen)"
keychain_path="$HOME/Library/Keychains/$keychain.keychain-db"
KEYCHAIN_PASSWORD=$(uuidgen)
export KEYCHAIN_PASSWORD
auth=$(mktemp -d)
cleanup() {
    local status=$?
    rm -f "$auth"/AuthKey_*.p8 || status=1
    rmdir "$auth" || status=1
    if [[ -f "$keychain_path" ]]; then
        mise run match:delete-keychain "$keychain" || exit 1
    fi
    exit "$status"
}
trap cleanup EXIT
if [[ -z "${FASTLANE_API_TOKEN_JSON:-}" ]]; then
    FASTLANE_API_TOKEN_JSON=$(cat fastlane-copy.json)
    export FASTLANE_API_TOKEN_JSON
fi
credentials=$("$executor" deploy apple-token resolve --directory "$auth" --keep-files)
key_id=$(sed -n 's/^keyID=//p' <<<"$credentials")
issuer=$(sed -n 's/^issuerID=//p' <<<"$credentials")
key="$auth/AuthKey_$key_id.p8"
[[ -n "$issuer" && -n "$key_id" && -f "$key" ]] || exit 1

mise run match --type Notary --platform macOS --keychain "$keychain"
unset FASTLANE_API_TOKEN_JSON AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY ENCRYPTION_SECRET P12_PASSWORD
unset APP_STORE_CONNECT_API_KEY_KEY KEY_PASSWORD KEYCHAIN_PASSWORD
installer=$(security find-identity -v "$keychain_path" | awk '/"Developer ID Installer: .*\(FBZ344S5M3\)"/ {print $2}')
if [[ ! "$installer" =~ ^[[:xdigit:]]{40}$ ]]; then
    echo "Expected one Developer ID Installer identity in the temporary keychain" >&2
    exit 1
fi

archive="$stage/CalculatorApp.xcarchive"
xcodebuild archive -project "$stage/Calculator.xcodeproj" -scheme CalculatorApp \
    -configuration Release -destination 'generic/platform=macOS' -archivePath "$archive" \
    -derivedDataPath "$stage/DerivedData" CURRENT_PROJECT_VERSION="$build" MARKETING_VERSION="$version" \
    CALCULATOR_NOTARY_PROFILE="$CALCULATOR_NOTARY_PROFILE" OTHER_CODE_SIGN_FLAGS="--timestamp"
app="$archive/Products/Applications/CalculatorApp.app"
codesign --verify --deep --strict "$app"
pkg="$stage/CalculatorApp-$version-$build.pkg"
productbuild --component "$app" /Applications --keychain "$keychain_path" --sign "$installer" --timestamp "$pkg"
pkgutil --check-signature "$pkg"
xcrun notarytool submit "$pkg" --key "$key" --key-id "$key_id" --issuer "$issuer" \
    --wait --output-format json > "$stage/notary.json"
if [[ $(plutil -extract status raw "$stage/notary.json") != Accepted ]]; then
    echo "Notarization was not accepted. See $stage/notary.json" >&2
    exit 1
fi
xcrun stapler staple "$pkg"
xcrun stapler validate "$pkg"
echo "Notarized installer: $pkg"
