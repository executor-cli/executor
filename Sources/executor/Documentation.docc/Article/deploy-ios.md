# Deploy an iOS app with Executor

Set up encrypted S3 signing assets, archive with a disposable keychain, and upload an IPA to App Store Connect.

## Overview

If your encrypted signing files live in Git, follow <doc:match-git> for the signing step. The Makefile below uses S3.

Use the Makefile at the end of this guide from the app's project root. **`deploy-ios` uploads to App Store Connect.** Run `audit-signing` first to check S3 selection and decryption without installing anything.

This example covers one app bundle ID and one Apple team. For extensions, arrange compatible profiles for every target separately. The install command below selects only the named app.

## 1. Prepare the Mac and signing inputs

- Use a macOS runner with Xcode selected, a shared scheme, Apple Generic Versioning configured for `agvtool`, and a clean checkout. Deploy changes the build number and marketing version.
- Put `executor` on PATH. From the Executor checkout you can run `swift build -c release` and add `$(swift build -c release --show-bin-path)` to PATH. Check `executor deploy run --help`. Install the AWS CLI on the machine that publishes assets.
- Export your Apple Distribution identity **including its private key** as `distribution.p12`. Keep the export password. A `.cer` alone cannot sign. If you have the matching certificate, save it as `distribution.cer`.
- Download an unexpired App Store provisioning profile for the app, team and distribution certificate. Save it as `app.mobileprovision`. Keep the originals in a private directory outside the checkout.
- In Xcode, configure Release signing for the same team, bundle ID and profile. Save the `ExportOptions.plist` from a successful local App Store Connect export. Use local export, since Executor validates and uploads the IPA separately. For manual signing, check `teamID` and the `provisioningProfiles` mapping from each bundle ID to its profile name.

## 2. Create a private signing bucket

In the S3 console, create a dedicated bucket in your chosen region. Leave [Block Public Access](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html) enabled. Use separate publisher and build credentials. For the example below, grant the build identity this IAM policy after replacing the bucket and team values.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::example-private-ios-signing"
    },
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::example-private-ios-signing/ABCDE12345/*"
    }
  ]
}
```

Executor lists from the bucket root and filters locally. A policy requiring a team prefix on the list request will reject that request. The publisher needs `s3:PutObject` for the team objects. See [AWS S3 policy actions](https://docs.aws.amazon.com/AmazonS3/latest/userguide/using-with-s3-policy-actions.html).

Set these values in both environments, replacing the examples.

```sh
export TEAM_ID=ABCDE12345 APP=com.example.app
export AWS_BUCKET_NAME=example-private-ios-signing AWS_REGION=eu-west-1
export AWS_S3_ENDPOINT="https://s3.$AWS_REGION.amazonaws.com"
```

Inject secrets from a password manager or masked CI variables. Keep shell tracing off.

| Variable | Used for |
|---|---|
| `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` | Build identity for Executor. The pinned S3 client supplies static credentials with no session token. An AWS CLI profile alone does not configure Executor. |
| `ENCRYPTION_SECRET` | Same outer encryption password on the publisher and runner for every asset. Store a recovery copy separately. |
| `P12_PASSWORD` | Password chosen when exporting the original PKCS#12 identity. |
| `KEYCHAIN_PASSWORD` | New password for the disposable build keychain. Never supply your login password. |
| `API_TOKEN_JSON` | Path to the private App Store Connect JSON file described in step 5. |

## 3. Encrypt copies, verify them and publish

Use these exact case-sensitive keys with `--system-type optimized --team-id ABCDE12345 --type AppStore --platform iOS`. The top-level directory is the Apple team ID. The profile folder is the bundle ID.

```text
ABCDE12345/
├── certs/AppStore/distribution.p12
├── certs/AppStore/distribution.cer       (optional)
└── AppStore/com.example.app/app.mobileprovision
```

On the publisher, configure the AWS CLI with write access. Set `ASSETS` to the private originals directory. The script encrypts copies in place, decrypts a second copy for comparison, then uploads only the encrypted files. Review the keys before running it because publishing replaces objects at those keys.

```sh
export ASSETS="$HOME/private/ios-signing"
(
  set -eu
  umask 077
  : "${ENCRYPTION_SECRET:?required}" "${TEAM_ID:?required}" "${APP:?required}"
  : "${AWS_BUCKET_NAME:?required}" "${AWS_REGION:?required}" "${AWS_S3_ENDPOINT:?required}"
  work=$(mktemp -d)
  trap 'rm -r "$work"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
  cd "$work"
  set -- distribution.p12 app.mobileprovision
  if test -f "$ASSETS/distribution.cer"; then set -- "$@" distribution.cer; fi
  for file do
    test -s "$ASSETS/$file"
    cp "$ASSETS/$file" "$file"
    executor security encrypt "$file"
    test -s "$file"
    if cmp -s "$ASSETS/$file" "$file"; then echo "Unchanged $file" >&2; exit 1; fi
    cp "$file" "check-$file"
    executor security decrypt "check-$file"
    cmp "$ASSETS/$file" "check-$file"
  done
  for file do
    case "$file" in
      *.mobileprovision) key="$TEAM_ID/AppStore/$APP/$file" ;;
      *) key="$TEAM_ID/certs/AppStore/$file" ;;
    esac
    aws s3 cp "$file" "s3://$AWS_BUCKET_NAME/$key" \
      --region "$AWS_REGION" --endpoint-url "$AWS_S3_ENDPOINT"
  done
)
```

Both Executor commands accept `--password` as an override. Prefer `ENCRYPTION_SECRET` to avoid putting the password in the command line. Omit `--enable-enc-extension` because the matcher expects the original extensions. Never decrypt in the upload directory and then sync the whole directory.

Use [`aws s3 cp`](https://docs.aws.amazon.com/cli/latest/reference/s3/cp.html) for explicit keys. `executor security push` currently passes the absolute local path as the destination and does not encrypt the file.

## 4. Audit from the build runner

Save the example below as `Makefile.deploy` in your app root, or include it with `include Makefile.deploy` in your existing Makefile. With the build credentials and `ENCRYPTION_SECRET` exported, run the following.

```sh
make -f Makefile.deploy audit-signing
```

The target runs this command in a private temporary directory and deletes the local plaintext afterward. If running it manually, set `work` to your own empty private directory and remove it afterward.

```sh
executor security match install remote-storage "$APP" \
  --team-id "$TEAM_ID" --type AppStore --platform iOS --system-type optimized \
  --directory "$work" --dry-run --verbose
```

Inspect the matched keys. Dry-run can succeed with zero matches, so the Makefile also checks for the two required files by name. A full install checks the private key, profile expiry, team, bundle and certificate compatibility. Dry-run alone does not prove signing will work.

| Install option | Purpose |
|---|---|
| `--endpoint`, `--region`, `--bucket`, `--client-timeout` | Override `AWS_S3_ENDPOINT`, `AWS_REGION`, `AWS_BUCKET_NAME` and `AWS_S3_CLIENT_TIMEOUT` (seconds). |
| `--access-key-id`, `--secret-key` | Override the AWS credential variables. Prefer the environment. |
| `--keychain` | Disposable name without a path or extension. Use the same name for installation, deployment and deletion. |
| `--keychain-password`, `--p12-password` | Override the two distinct passwords from step 2. |

## 5. Configure upload credentials and deploy

Use a private JSON file with this structure. Replace the sample values and include the full PEM with escaped line breaks. Keep it outside the repository. An existing `fastlane.json` takes precedence, so the recipe stops if one exists.

```json
{
  "key_id": "KEYID12345",
  "issuer_id": "your-issuer-uuid",
  "key": "-----BEGIN PRIVATE KEY-----\nREPLACE_WITH_KEY_DATA\n-----END PRIVATE KEY-----",
  "duration": 1200,
  "in_house": false
}
```

```sh
export API_TOKEN_JSON="$HOME/private/app-store-connect.json"
make -f Makefile.deploy deploy-ios BUILD=342 VERSION=1.4.0 \
  SCHEME="Example" EXPORT_OPTIONS_PLIST="$PWD/ExportOptions.plist"
```

The recipe generates a unique keychain name, installs the assets, and passes the JSON through `FASTLANE_API_TOKEN_JSON` only to `executor deploy run`. That command archives, exports, validates and uploads. Executor appends `<scheme>_iOS` under each output root in `build/executor-<UUID>/`. Keep artifacts private.

**Optional Sentry.** Add `SENTRY_PROJECT_ID=my-project` to the make invocation and inject `SENTRY_ORGANIZATION` and `SENTRY_AUTH_TOKEN`. With no project, Executor skips Sentry silently. With a project and no `sentry-cli`, Executor logs an INFO message to the terminal and `app.log` and continues. Installed CLI errors still fail the job. A release or dSYM failure can occur after Apple accepted the upload, so check App Store Connect before retrying.

## 6. Cleanup and recovery

**An existing build keychain with the requested name is disposable and may be deleted.** Never use `login` or a personal keychain. Executor resolves the name for archive signing and registers the keychain for export. It leaves the user default alone.

After successful installation, the shell trap deletes the named keychain on exit, including deployment failure. It preserves the deploy command's status and reports cleanup errors separately. Deletion also attempts to restore replaced profiles and remove session-created profiles. Serialize jobs using the same macOS account.

After an interrupted job, use only the exact disposable name printed by that job. Inspect the current list and default before and after cleanup.

```sh
security login-keychain
security default-keychain -d user
security list-keychains -d user
executor security keychain delete executor-REPLACE-WITH-JOB-UUID --verbose
security list-keychains -d user
```

If a profile was edited after installation, review the cleanup error before retrying. Do not reset the login keychain or replace the entire search list. The repository includes a detailed signing review in `docs/deployment-signing-review.md`.


## Makefile example

The same recipe is available in `docs/Makefile.deploy` in the Executor repository. Keep the leading tabs on recipe lines.

```makefile
# Run from the app project root. See the DocC article "Deploy an iOS app with Executor" for inputs and secret variables.
SHELL := /bin/sh
EXECUTOR ?= executor
APP ?= com.example.app
TEAM_ID ?= ABCDE12345
SCHEME ?= Example
EXPORT_OPTIONS_PLIST ?= ExportOptions.plist
SENTRY_PROJECT_ID ?=

.PHONY: audit-signing deploy-ios
audit-signing:
	@set -eu; umask 077; \
	work=$$(mktemp -d); \
	trap 'rm -r "$$work"' EXIT; \
	trap 'exit 130' INT; trap 'exit 143' TERM; \
	"$(EXECUTOR)" security match install remote-storage "$(APP)" \
	    --team-id "$(TEAM_ID)" --system-type optimized --type AppStore --platform iOS \
	    --directory "$$work" --dry-run --verbose; \
	test -s "$$work/$(TEAM_ID)/certs/AppStore/distribution.p12"; \
	test -s "$$work/$(TEAM_ID)/AppStore/$(APP)/app.mobileprovision"

deploy-ios:
	@set -eu; umask 077; \
	test -n "$(BUILD)" && test -n "$(VERSION)" || { echo "Set BUILD and VERSION" >&2; exit 1; }; \
	test -s "$(EXPORT_OPTIONS_PLIST)" && test -s "$(API_TOKEN_JSON)" || \
	    { echo "Check EXPORT_OPTIONS_PLIST and API_TOKEN_JSON" >&2; exit 1; }; \
	test ! -e fastlane.json || { echo "Existing fastlane.json takes precedence" >&2; exit 1; }; \
	keychain="executor-$$(uuidgen)"; \
	out="$$PWD/build/$$keychain"; \
	mkdir -p "$$out/archive" "$$out/export"; \
	echo "Signing keychain $$keychain, outputs $$out"; \
	"$(EXECUTOR)" security match install remote-storage "$(APP)" \
	    --team-id "$(TEAM_ID)" --system-type optimized --type AppStore --platform iOS \
	    --keychain "$$keychain" --verbose; \
	cleanup() { \
	    status=$$?; trap - EXIT INT TERM; \
	    "$(EXECUTOR)" security keychain delete "$$keychain" --verbose || \
	        echo "Cleanup failed. Retry executor security keychain delete $$keychain" >&2; \
	    exit "$$status"; \
	}; \
	trap cleanup EXIT; trap 'exit 130' INT; trap 'exit 143' TERM; \
	token=$$(cat "$(API_TOKEN_JSON)"); \
	set --; \
	if test -n "$(SENTRY_PROJECT_ID)"; then set -- --sentry-project-id "$(SENTRY_PROJECT_ID)"; fi; \
	FASTLANE_API_TOKEN_JSON="$$token" "$(EXECUTOR)" deploy run "$(BUILD)" "$(VERSION)" \
	    --scheme "$(SCHEME)" --platform iOS --keychain "$$keychain" \
	    --archive-path "$$out/archive" --export-archive-path "$$out/export" \
	    --export-options-plist "$(EXPORT_OPTIONS_PLIST)" --verbose "$$@"
```
