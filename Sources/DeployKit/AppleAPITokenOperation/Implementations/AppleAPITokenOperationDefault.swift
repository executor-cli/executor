import ExecutorCore
import Foundation
import Path
import SecurityKit

struct AppleAPITokenOperationDefault: AppleAPITokenOperation, Sendable {
    let directory: AbsolutePath
    let fileManager: FileManagerProtocol
    let verbose: Bool
    let jsonDecoder: JSONDecoder
    let environment: @Sendable () -> [String: String]

    private var fastlaneFile: AbsolutePath {
        directory.appending(component: "fastlane.json")
    }

    @discardableResult
    func loadFastlaneAPIToken() throws -> FastlaneAPITokenJSONModel {
        let jsonModel = try loadJSONFile()

        // apiKey. Required for JWT authentication (in lieu of username/password).
        // This option will search the following directories in sequence for a private key file
        // with the name of 'AuthKey_<api_key>.p8': './private_keys', '~/private_keys', '~/.private_keys',
        // and '~/.appstoreconnect/private_keys'. Additionally, you can set environment variable
        // $API_PRIVATE_KEYS_DIR
        // or a user default API_PRIVATE_KEYS_DIR to specify the directory where your AuthKey file is located.

        let keyData = jsonModel.key.data(using: .utf8)
        let keyP8 = directory.appending(component: "AuthKey_\(jsonModel.keyID).p8")
        fileManager.createFile(atPath: keyP8.pathString, contents: keyData, attributes: nil)
        if verbose {
            print("Created \(keyP8)")
        }
        return jsonModel
    }

    func unloadFastlaneAPIToken() throws {
        let jsonModel = try loadJSONFile()
        let keyP8 = directory.appending(component: "AuthKey_\(jsonModel.keyID).p8")
        if fileManager.fileExists(atPath: keyP8.pathString) {
            try fileManager.removeItem(atPath: keyP8.pathString)
        }
        if verbose {
            print("Removed \(keyP8)")
        }
    }

    func deleteFastlaneAPITokenFile() throws {
        if fileManager.fileExists(atPath: fastlaneFile.pathString) {
            try fileManager.removeItem(atPath: fastlaneFile.pathString)
            if verbose {
                print("Removed \(fastlaneFile)")
            }
        }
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
