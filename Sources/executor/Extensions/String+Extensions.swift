import CommandLineKit
import Files
import Foundation

extension String {
    /// Find all xcresult's inside the derived data
    /// - Returns: An array of xcresult's location path
    public func extractDerivedDataPath() throws -> [String] {
        do {
            let derivedDataFolder = try Folder(path: self)

            guard let logsFolder = derivedDataFolder
                .subfolders
                .first(where: { $0.name == "Logs" }) else {
                throw ExecutorError("error: no \"Logs\" directory in DerivedData directory")
            }
            guard let testFolder = logsFolder
                .subfolders
                .first(where: { $0.name == "Test" }) else {
                throw ExecutorError("error: no \"Test\" directory in DerivedData/Logs directory")
            }

            let resultFolders = testFolder
                .subfolders
                .filter { $0.extension == "xcresult" }

            guard !resultFolders.isEmpty else {
                throw ExecutorError("error: no test result in DerivedData/Logs/Test directory")
            }

            return resultFolders.map(\.path)
        } catch {
            throw ExecutorError("error: \(error)")
        }
    }

    /// Fill the log file
    /// - Parameter extension: The log extension the default is `log`
    /// - Returns: The log file inside the directory
    public func extractLogPath(logExtension extension: String = "log") throws -> String {
        do {
            let derivedDataFolder = try Folder(path: self)

            let resultLog = derivedDataFolder
                .files
                .filter { $0.extension == `extension` && $0.name != "app.log" }

            guard let lastLog = resultLog.map(\.path).last else {
                throw ExecutorError("No log file found")
            }

            return lastLog
        } catch {
            throw ExecutorError("error: \(error)")
        }
    }
}
