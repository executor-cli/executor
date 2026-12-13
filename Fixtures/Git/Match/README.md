# Git Match fixture

This fixture uses Git only. It never needs AWS credentials, installs a profile or imports a signing identity. Run the tasks from `Fixtures/Git/Match`.

## Test without a remote

```sh
mise run smoke
```

The test creates a temporary repository with an empty signing layout on `main` and encrypted sample files on `release/signing`. A test-only Git wrapper redirects the sample HTTPS URL to that repository. The test checks the branch, token handling, team and app filters, and decrypted bytes. It removes the temporary checkout afterward. The production CLI still accepts HTTPS only.

To inspect the sample repository or prepare your own private test remote, run these commands once.

```sh
mise run seed
git -C .signing ls-tree -r --name-only release/signing
```

The ignored `.signing` directory contains a standalone Git repository. The seed task refuses to overwrite an existing directory. The files are encrypted text placeholders. Their public test password is `fixture-only`. Never reuse it for real assets. The fixture never pushes anything.

## Audit an HTTPS branch

1. Run `mise run setup` to build the local Executor and create an ignored `.env` from `.env.dist`.
2. Set `MATCH_GIT_URL` to the final HTTPS repository URL and provide a read-only `MATCH_GIT_ACCESS_TOKEN`. Use a server that accepts the username `oauth2` and the token as its password. Keep credentials out of the URL.
3. For a remote containing the seeded branch, use the template’s branch, team and bundle ID and set `ENCRYPTION_SECRET=fixture-only`. For real assets, use your branch, team, bundle ID and actual decryption secret.
4. Run `mise run audit`. The task calls `executor security match install git` with `--dry-run` and fails if either category is empty.

The sample should match `TEAM/certs/AppStore/distribution.cer`, `TEAM/certs/AppStore/distribution.p12` and `TEAM/profiles/AppStore/com.example.app/test.mobileprovision`. The other team and app must stay out of the matched sections. A successful dry run checks fetching and decryption. It does not prove that the files can sign an app.
