import Foundation

public enum CertificateFormat: String, CaseIterable, Sendable, Codable {
    case cer
    case p12
}

extension CertificateFormat {
    public var fileExtension: String {
        "\(rawValue)"
    }
}
