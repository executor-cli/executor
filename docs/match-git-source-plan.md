# Git signing assets for Match

Use Git when the encrypted signing files already live on a private HTTPS branch. S3 remains the default. Choose one source per command. A failed Git operation stops the command without trying S3.

## Prepare a branch

Copy the encrypted S3 objects byte for byte, using each object key as its path at the repository root. Keep the team ID as the first directory. For example, the optimized iOS layout is

```text
TEAMID/certs/AppStore/distribution.cer
TEAMID/certs/AppStore/distribution.p12
TEAMID/profiles/AppStore/com.example.calculator/Calculator.mobileprovision
```

Use the same collection names and filenames as S3 for Development and Notary. Keep secrets and decrypted files out of the repository. Use regular Git blobs up to 16 MiB per file. Git LFS pointers, symlinks and submodules are unsupported.

## Try a dry run

Supply `ENCRYPTION_SECRET` and a read-only `MATCH_GIT_ACCESS_TOKEN` through your secret manager. The HTTPS server must accept the token as a password with username `oauth2`. To use an existing variable named `access_token`, pass `--access-token-env access_token`. Never include the token in the URL or command arguments.

```sh
export MATCH_GIT_URL=https://git.example.com/mobile/signing.git
export MATCH_GIT_BRANCH=release/signing
executor security match install git com.example.calculator \
  --team-id TEAMID --type AppStore --platform iOS --dry-run
```

Use `--repository` and `--branch` to override the environment. The default branch is `main`. The same options work with `security match certs git` and `security match profiles git`. Check the audit for the expected certificate, private key and profile before installing. Git dry runs remove temporary files and skip installation.

For Calculator, build this branch with `mise run build` at the repository root. In the fixture environment set `MATCH_SOURCE=git`, `MATCH_GIT_TEAM_ID`, and the URL, branch and secrets above. Repeat the dry run with `fr.intech-consulting.calculator` and the real team ID. Then use the existing Calculator deployment tasks. Full installation also needs the usual signing passwords and recreates the dedicated build keychain. Restore `MATCH_SOURCE=remote-storage` to return to S3.

## Implementation and verification

1. The CLI selects the source. Executor resolves Git with `FileManager.searchPathForCLI(withName: "git")` and runs the resolved executable with `--version`. Only the exit status matters.
2. The Git adapter validates the HTTPS URL and branch, then performs one shallow bare clone of that branch. It passes the token through a temporary askpass helper during clone. There is no SSH or provider API. A bare clone downloads the branch snapshot, including other teams if present. Use separate repositories when teams require separate access controls.
3. The adapter verifies the branch and indexes only the requested team's certs and profiles. It reads blobs by object ID. Both adapters implement `SigningAssetStore`. Match shares file selection, decryption, validation and installation across Git and S3.
4. The factory removes the private workspace after success or failure. Run `swift test --filter GitSigningAssetStoreTests` for the offline branch and credential tests. Before rollout, verify the dry run against the intended server and compare its selection with S3.
