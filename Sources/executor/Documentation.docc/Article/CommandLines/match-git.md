# Use Git for signing certificates and profiles

Fetch encrypted signing files from a private HTTPS branch and check the selection before installing anything on macOS.

## Choose a starting point

- To try Match without AWS credentials, a remote repository or a signing identity, start with <doc:git-match-fixture>.
- To use an existing private repository, follow the steps below. Run `executor security match install git --help` to confirm your binary includes the Git source.

## Prepare the repository

Keep the same paths and encrypted bytes you use for S3. Put the Apple team ID at the repository root. For example, an iOS App Store build using the default `optimized` layout needs these paths.

```text
TEAM123456/certs/AppStore/distribution.cer
TEAM123456/certs/AppStore/distribution.p12
TEAM123456/profiles/AppStore/com.example.calculator/Calculator.mobileprovision
```

Replace `TEAM123456` and `com.example.calculator` throughout this guide. Commit regular encrypted files up to 16 MiB each. Keep passwords, tokens and decrypted signing material out of Git. Match rejects symlinks, submodules and Git LFS pointers in place of signing files.

> Important: Match downloads a shallow snapshot of the branch. The required `--team-id` limits which files Match selects. Anyone with repository read access can still download other teams' encrypted files.

## Configure access

Install the Git CLI in a standard location. Executor locates Git and runs `git --version` before cloning. It accepts any version that supports the required commands.

Use the final HTTPS clone URL without credentials, query parameters or redirects. SSH URLs are unsupported. Supply both secrets through your CI secret store or local environment.

| Variable | Purpose |
| --- | --- |
| `MATCH_GIT_ACCESS_TOKEN` | Read-only access token. The HTTPS server must accept `oauth2` as the username and the token as the password. |
| `ENCRYPTION_SECRET` | Secret used to encrypt the signing files. Match uses it to decrypt the selected files. |

Set the repository and branch for the following commands. If you omit the branch, Executor uses `main`.

```bash
export MATCH_GIT_URL="https://git.example.com/mobile/signing.git"
export MATCH_GIT_BRANCH="release/signing"
```

## Audit the selection

Run a dry run first. Check that the report includes the distribution identity and the profile for your bundle ID. Git dry runs skip keychain and profile installation. Executor removes the clone and fetched files when the command finishes, even when you specify `--directory`.

```bash
executor security match install git com.example.calculator \
  --team-id TEAM123456 --type AppStore --platform iOS --dry-run
```

To investigate a missing file, inspect certificates and profiles separately.

```bash
executor security match certs git \
  --team-id TEAM123456 --type AppStore --platform iOS --dry-run

executor security match profiles git com.example.calculator \
  --team-id TEAM123456 --type AppStore --platform iOS --dry-run
```

For a single invocation, `--repository` and `--branch` override the environment. If CI already stores the token in a variable named `access_token`, pass its **name** to `--access-token-env`. Never pass the token value as an argument.

```bash
executor security match install git com.example.calculator \
  --repository https://git.example.com/mobile/signing.git \
  --branch release/signing --access-token-env access_token \
  --team-id TEAM123456 --type AppStore --platform iOS --dry-run
```

## Install into a dedicated build keychain

Supply `KEYCHAIN_PASSWORD` for the build keychain and `P12_PASSWORD` for the private key archive. Keep the Git and decryption secrets available. Choose a disposable keychain name. **Full installation deletes and recreates the named build keychain.**

```bash
executor security match install git com.example.calculator \
  --team-id TEAM123456 --type AppStore --platform iOS \
  --keychain calculator-build
```

Each invocation fetches the branch again. If it changed after the audit, repeat the dry run before installing. A Git failure stops the command. To use S3 again, choose `remote-storage` as described in <doc:match-install>.

## Use Git with Calculator

Build the current release binary from the Executor repository root. The Calculator tasks use that binary.

```bash
mise run build
cd Fixtures/Xcode/Calculator
test -e .env || (umask 077 && cp .env.dist .env)
```

Set these values in Calculator's ignored `.env`, replacing the sample team and repository. Supply `MATCH_GIT_ACCESS_TOKEN`, `ENCRYPTION_SECRET`, `KEYCHAIN_PASSWORD` and `P12_PASSWORD` separately through the environment or the same private file. The Calculator task uses the bundle ID `fr.intech-consulting.calculator`.

```text
MATCH_SOURCE=git
MATCH_GIT_TEAM_ID=TEAM123456
MATCH_GIT_URL=https://git.example.com/mobile/signing.git
MATCH_GIT_BRANCH=release/signing
```

From the fixture directory, load the mise environment for a dry run. Verify that the report lists the expected private key archive and Calculator profile before running the install command.

```bash
mise exec -- bash -c '../../../.build/release/executor security match install git fr.intech-consulting.calculator --team-id "$MATCH_GIT_TEAM_ID" --type AppStore --platform iOS --dry-run'
```

With real signing files, run `mise run match --type AppStore --platform iOS --keychain calculator-build`. This recreates the named build keychain. Set `MATCH_SOURCE=remote-storage` to switch the fixture back to S3.

## Topics

### Practice with a test repository

- <doc:git-match-fixture>
