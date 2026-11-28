import Foundation

extension String {
    /// Strips PEM `-----BEGIN/END PRIVATE KEY-----` headers and all whitespace, returning the raw Base64
    /// content.
    public func privateKeyContent() -> String {
        replacingOccurrences(of: "-----BEGIN PRIVATE KEY-----", with: "")
            .replacingOccurrences(of: "-----END PRIVATE KEY-----", with: "")
            .components(separatedBy: .whitespacesAndNewlines)
            .joined()
    }
}
