import Path

extension AbsolutePath {
    var schemeName: String {
        parentDirectory.basename
    }
}
