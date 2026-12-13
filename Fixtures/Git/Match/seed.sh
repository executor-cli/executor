#!/usr/bin/env bash
# Synthetic data only. Never read or copy files from the user's signing store.
set -euo pipefail
umask 077
mkdir "${1:?Pass a new directory}"
cd "$1"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
git init -q --template= .
git checkout -q -b main
commit() {
    git -c user.name=Fixture -c user.email=fixture@example.invalid commit -qm "$1"
}
echo "Signing assets are on release/signing." > README.md
git add README.md
commit "Empty default branch"
git checkout -q -b release/signing
for file in TEAM/certs/AppStore/distribution.{cer,p12} \
            TEAM/profiles/AppStore/com.example.app/test.mobileprovision \
            TEAM/profiles/AppStore/com.example.other/other.mobileprovision \
            OTHER/certs/AppStore/distribution.p12; do
    mkdir -p "$(dirname "$file")"
    printf 'Synthetic %s\n' "$file" | openssl enc -aes-256-cbc -pbkdf2 -a -md md5 \
        -pass pass:fixture-only -out "$file"
done
git add TEAM OTHER
commit "Synthetic encrypted signing assets"
git checkout -q main
git ls-tree -r --name-only release/signing
