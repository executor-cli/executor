import Foundation
import Testing
@testable import DeployKit

struct AgvToolOperationTests {
    private func makeProject(marketingVersion: String) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appending(path: "agvtool-\(UUID().uuidString)")
        let project = directory.appending(path: "App.xcodeproj")
        try FileManager.default.createDirectory(at: project, withIntermediateDirectories: true)
        let pbxproj = """
        buildSettings = {
            CURRENT_PROJECT_VERSION = 1;
            MARKETING_VERSION = \(marketingVersion);
        };
        buildSettings = {
            MARKETING_VERSION = \(marketingVersion);
        };
        """
        try pbxproj.write(to: project.appending(path: "project.pbxproj"), atomically: true, encoding: .utf8)
        return directory
    }

    private func pbxproj(in directory: URL) throws -> String {
        try String(contentsOf: directory.appending(path: "App.xcodeproj/project.pbxproj"), encoding: .utf8)
    }

    @Test
    func setsEveryMarketingVersion() throws {
        let directory = try makeProject(marketingVersion: "1.0.0")
        defer { try? FileManager.default.removeItem(at: directory) }

        let updated = try AgvToolOperationDefault.setMarketingVersionBuildSetting(
            "2.1.0",
            inProjectsUnder: directory
        )

        #expect(updated == 1)
        let contents = try pbxproj(in: directory)
        #expect(contents.components(separatedBy: "MARKETING_VERSION = 2.1.0;").count == 3)
        #expect(contents.contains("CURRENT_PROJECT_VERSION = 1;"))
    }

    @Test
    func quotesVersionsWithSpecialCharacters() throws {
        let directory = try makeProject(marketingVersion: "\"1.0.0\"")
        defer { try? FileManager.default.removeItem(at: directory) }

        _ = try AgvToolOperationDefault.setMarketingVersionBuildSetting(
            "2.0.0-beta.1",
            inProjectsUnder: directory
        )

        #expect(try pbxproj(in: directory).contains(#"MARKETING_VERSION = "2.0.0-beta.1";"#))
    }

    @Test
    func directoryWithoutProjectChangesNothing() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "agvtool-empty-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        #expect(try AgvToolOperationDefault.setMarketingVersionBuildSetting(
            "2.0.0",
            inProjectsUnder: directory
        ) == 0)
    }
}
