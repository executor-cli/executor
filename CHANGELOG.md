## [1.1.0](https://github.com/executor-cli/executor/compare/1.0.2...1.1.0) (2026-12-13)

### Features

* **deploy:** select the App Store transporter and make validation opt-in ([#77](https://github.com/executor-cli/executor/issues/77)) ([3ae5d4b](https://github.com/executor-cli/executor/commit/3ae5d4b3af4fae655377886158e8f772d787684e))

## [1.0.2](https://github.com/executor-cli/executor/compare/1.0.1...1.0.2) (2026-12-13)

### Bug Fixes

* **deploy:** report altool exit status and redacted validation diagnostics ([#76](https://github.com/executor-cli/executor/issues/76)) ([3154f9d](https://github.com/executor-cli/executor/commit/3154f9d854db0d766af85202ad26441bd4734d71))
* **match:** allow dedicated build keychains without a login or default keychain ([#75](https://github.com/executor-cli/executor/issues/75)) ([a17703d](https://github.com/executor-cli/executor/commit/a17703d4f8c60bf48bc216dc660c1cab5c95b025))

## [1.0.1](https://github.com/executor-cli/executor/compare/1.0.0...1.0.1) (2026-12-13)

### Bug Fixes

* **match:** install app extension profiles alongside the host app ([#66](https://github.com/executor-cli/executor/issues/66)) ([86a1375](https://github.com/executor-cli/executor/commit/86a1375f9615a948bf44da68c9dac7314717b661))

# [1.0.0](https://github.com/executor-cli/executor/compare/0.30.1...1.0.0) (2026-12-12)


## Breaking Changes


* Replace `executor version` with `executor --version` (#59) ([b3ad9da](https://github.com/executor-cli/executor/commit/b3ad9daa40310b0babd99758b442eb47e6dd1133))


## Features


* Add Calculator signing, TestFlight deployment and macOS notarization ([#60](https://github.com/executor-cli/executor/pull/60)).
* log device discovery and version checks without raw inputs (#57) ([7bf39fe](https://github.com/executor-cli/executor/commit/7bf39fe187e112567c65e8b15e799621b39dc1a7))
* log coverage and JUnit steps without exposing inputs (#56) ([02aaa0f](https://github.com/executor-cli/executor/commit/02aaa0f9f66e0d1a4e9e7338debb83d86743714b))
* log build and archive steps without command details (#55) ([0f712f5](https://github.com/executor-cli/executor/commit/0f712f578f19e47b710d985f2c374e82b4cd86cf))
* one output pipeline for xcodebuild and docc (decorator chain) (#41) ([142dd3f](https://github.com/executor-cli/executor/commit/142dd3f078c52295917daf67726f7bf19ec5ce47))
* readable output with summary, CI annotations, --quiet and one log (#43) ([b45f454](https://github.com/executor-cli/executor/commit/b45f45407d72bd7593ab3c0c8eb0a3932a005e6b))


## Bug Fixes


* Prevent concurrent Xcode log formatters from crashing during regex initialization.
* persist command logs before exit and use the release token (#61) ([665e19f](https://github.com/executor-cli/executor/commit/665e19f117512ec8759c7683352459fa9e80d9c5))
* log deployment steps and failures with redacted secrets (#50) ([ff1a447](https://github.com/executor-cli/executor/commit/ff1a447e7e91473d2ceeff6b0cfc6b0625b60721))
* edit only the build keychain entry in the search list (#49) ([bf03ffe](https://github.com/executor-cli/executor/commit/bf03ffe7895ee2de1646baf1e84cdb4df37f7158))
* restore installed profiles when the build keychain is deleted (#48) ([56c33cc](https://github.com/executor-cli/executor/commit/56c33cc9be39137ad694f97fadb8122dbd43d395))
* xcode build and keychain add list (#47) ([beb6369](https://github.com/executor-cli/executor/commit/beb636912ec9bb08aeb6aa190df401f9eaf7a6e7))
* install profiles by uuid with rollback journal (#46) ([5743591](https://github.com/executor-cli/executor/commit/5743591c23d81cb2d9c40def14d1fc1c6b92c4ec))
* validate signing assets before touching the keychain (#45) ([b371b2f](https://github.com/executor-cli/executor/commit/b371b2f7781e401b0e4ab50fa25e724f708a9f87))


# [0.30.1](https://github.com/executor-cli/executor/compare/0.30.0...0.30.1) (2026-11-29)


## Bug Fixes


* unblock linux-arm64 release build and link ghcr image to repo (#20) ([d8ce428](https://github.com/executor-cli/executor/commit/d8ce428d16ba92be90b6d8fef9d64a4ae9bcd2f9))
* skip executor 0.28.5 on linux-arm64 ([fe9031c](https://github.com/executor-cli/executor/commit/fe9031c547103497c3d458382d14be219029801d))


# [0.30.0](https://github.com/executor-cli/executor/compare/0.29.0...0.30.0) (2026-11-28)


## Features


* migrate CI, release and Docker image to GitHub Actions and mise ([4578660](https://github.com/executor-cli/executor/commit/457866019e31c9ffc5fa69637db99169b6e3d353))


## Bug Fixes


* ship resource bundles in release binaries and build Docker on Swift 6.4.2 ([88d2e5b](https://github.com/executor-cli/executor/commit/88d2e5b1ac1444b1fcfe5c9db65a782112c1069d))
