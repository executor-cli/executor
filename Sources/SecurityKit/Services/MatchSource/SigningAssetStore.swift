import Foundation
import RemoteFilesStorage

/// Read-only input to Match. Keys include the team and folder, just like S3 object keys.
protocol SigningAssetStore: Sendable {
    func keys() async throws -> [String]
    func read(_ key: String) async throws -> Data
}

struct S3SigningAssetStore: SigningAssetStore {
    let client: any RemoteFilesStorage

    func keys() async throws -> [String] {
        try await client.ls(key: "")
    }

    func read(_ key: String) async throws -> Data {
        try await client.get(key: key)
    }
}
