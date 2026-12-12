/// The current version of the application.
///
/// The `version = "x.y.z"` literal below is rewritten by `bumpversion.sh` (see releaserc.yml);
/// keep that exact shape. Exposed (internal) so other commands can stamp the version, e.g. in
/// generated comment footers.
enum ExecutorVersion: Sendable {
    static let version = "0.30.1"
}
