/// The current version of the application.
///
/// The `version = "x.y.z"` literal below is rewritten by `.github/scripts/bumpversion.sh`.
/// Keep that exact shape. Exposed (internal) so other commands can stamp the version, e.g. in
/// generated comment footers.
enum ExecutorVersion: Sendable {
    static let version = "1.1.0"
}
