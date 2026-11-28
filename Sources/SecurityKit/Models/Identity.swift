import Foundation

public struct Identity: Codable, Sendable, Equatable {
    public let index: Int
    public let hash: String
    public let name: String

    public init(index: Int, hash: String, name: String) {
        self.index = index
        self.hash = hash
        self.name = name
    }
}
