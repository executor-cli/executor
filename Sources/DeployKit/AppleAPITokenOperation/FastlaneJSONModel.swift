import Foundation

public struct FastlaneAPITokenJSONModel: Decodable, Sendable {
    public let keyID: String
    public let issuerID: String
    public let key: String
    public let duration: TimeInterval
    public let inHouse: Bool

    public init(
        keyID: String,
        issuerID: String,
        key: String,
        duration: TimeInterval,
        inHouse: Bool
    ) {
        self.keyID = keyID
        self.issuerID = issuerID
        self.key = key
        self.duration = duration
        self.inHouse = inHouse
    }

    enum CodingKeys: String, CodingKey {
        case keyID = "key_id"
        case issuerID = "issuer_id"
        case key
        case duration
        case inHouse = "in_house"
    }
}
