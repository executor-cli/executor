# Test Git Match with a sample repository

Check branch selection, team filtering and decryption using encrypted placeholders before connecting Executor to a private HTTPS repository.

## Run the local test

Start at the root of an Executor checkout with mise, Swift, Git and OpenSSL available. The first Swift build may download package dependencies.

```bash
cd Fixtures/Git/Match
mise run smoke
```

The test creates a temporary repository. Its `main` branch contains a README and its `release/signing` branch holds encrypted placeholders for two teams and two apps. A test-only wrapper redirects the sample HTTPS URL to this repository. The test verifies the selected files and their decrypted contents, then removes the checkout. It never imports a signing identity or installs a profile.

## Inspect the branch layout

To keep a sample repository for inspection, run `seed` once from the same directory. It creates the ignored `.signing` directory and refuses to overwrite an existing one. If it already exists, skip the first command.

```bash
mise run seed
git -C .signing ls-tree -r --name-only main
git -C .signing ls-tree -r --name-only release/signing
```

For team `TEAM`, bundle ID `com.example.app` and an iOS App Store build, expect only these three paths in the matched sections.

```text
TEAM/certs/AppStore/distribution.cer
TEAM/certs/AppStore/distribution.p12
TEAM/profiles/AppStore/com.example.app/test.mobileprovision
```

The other team's certificate and the profile for `com.example.other` must stay out of the matched sections. The sample contains encrypted text and cannot sign an app.

## Audit an HTTPS branch

The production CLI requires HTTPS. A local `.signing` path cannot serve as its remote. Use an existing signing repository or publish the sample branch to an empty private test repository you control. The fixture never pushes files.

Run `mise run setup` from `Fixtures/Git/Match`. It builds the debug CLI and creates a private `.env` from `.env.dist` if missing. Configure these values in `.env`.

| Setting | Value for a remote containing the sample branch |
| --- | --- |
| `MATCH_GIT_URL` | Final HTTPS clone URL without credentials or redirects |
| `MATCH_GIT_BRANCH` | `release/signing` |
| `MATCH_GIT_TEAM_ID` | `TEAM` |
| `MATCH_APP_ID` | `com.example.app` |
| `MATCH_GIT_ACCESS_TOKEN` | Read-only token accepted as the password for username `oauth2` |
| `ENCRYPTION_SECRET` | `fixture-only` for the public sample data only |

For a real repository, substitute its branch, team, bundle ID and encryption secret. Keep the token and secret out of Git. Run the audit from the fixture directory.

```bash
mise run audit
```

The task uses `security match install git` with `--dry-run` and fails if either category is empty. It does not need S3 settings or a keychain password. The Git workspace is removed after the audit.

## Diagnose an unexpected result

- **Clone failed** — Check the final HTTPS URL, token read access and branch name. The ref must be a branch.
- **No matches** — Check the team directory at the repository root, the `AppStore` folder and the exact bundle ID. The sample's `main` branch intentionally has no assets.
- **Decryption failed** — Check that the selected branch uses the configured encryption secret and contains the original encrypted bytes.

For installation with real signing assets, see <doc:match-git>.
