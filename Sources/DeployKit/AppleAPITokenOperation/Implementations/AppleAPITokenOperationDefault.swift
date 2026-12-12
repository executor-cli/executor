import ExecutorCore
import Foundation
import Path
import SecurityKit

struct AppleAPITokenOperationDefault: AppleAPITokenOperation, Sendable {
    let inputDirectory: AbsolutePath
    private let uploadKey = UploadKey()
    var directory: AbsolutePath {
        uploadKey.directory
    }

    let fileManager: FileManagerProtocol
    let verbose: Bool
    let jsonDecoder: JSONDecoder
    let environment: @Sendable () -> [String: String]

    private var fastlaneFile: AbsolutePath {
        inputDirectory.appending(component: "fastlane.json")
    }

    @discardableResult
    func loadFastlaneAPIToken() throws -> FastlaneAPITokenJSONModel {
        let jsonModel = try loadJSONFile()
        try uploadKey.write(jsonModel, using: fileManager)
        return jsonModel
    }

    func unloadFastlaneAPIToken() throws {
        try uploadKey.remove(using: fileManager)
    }

    func deleteFastlaneAPITokenFile() throws {
        // Input credentials belong to the caller. Executor never creates fastlane.json.
    }

    private func loadJSONFile() throws -> FastlaneAPITokenJSONModel {
        print("fastlaneFile: \(fastlaneFile)")
        let data: Data? = if fileManager.fileExists(atPath: fastlaneFile.pathString) {
            fileManager.contents(atPath: fastlaneFile.pathString)
        } else {
            environment()["FASTLANE_API_TOKEN_JSON"]?.data(using: .utf8)
        }

        guard let data, !data.isEmpty else {
            throw AppleAPITokenError.fastlaneFileNotFound
        }

        if verbose {
            print("Loaded \(fastlaneFile)")
        }
        return try jsonDecoder.decode(FastlaneAPITokenJSONModel.self, from: data)
    }
}
