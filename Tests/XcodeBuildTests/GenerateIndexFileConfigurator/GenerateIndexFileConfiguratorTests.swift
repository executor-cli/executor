import Path
import XCTest
@testable import XcodeBuild

final class GenerateIndexFileConfiguratorTests: XCTestCase {
    func test_generate_index_file_for_documentation() throws {
        // GIVEN
        let scheme = "executor"
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorDefault(indexFileContent: "")
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentation(
            doccarchive: doccarchive
        )

        // THEN
        let expected = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Redirecting...</title>
        <meta http-equiv="refresh" content="0; url=/documentation/\(scheme)/">
        <script type="text/javascript">
        window.location.href = "/documentation/\(scheme)/";
        </script>
        </head>
        <body>
            <p>If you are not redirected automatically, follow this <a href="/documentation/\(
                scheme
            )/">Link</a>.</p>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }

    func test_generate_index_file_for_documentation_when_hosting_path_not_empty() throws {
        // GIVEN
        let scheme = "executor"
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorDefault(indexFileContent: "")
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentation(
            doccarchive: doccarchive,
            hostingBasePath: "/repository/executor"
        )

        // THEN
        let expected = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Redirecting...</title>
        <meta http-equiv="refresh" content="0; url=/repository/executor/documentation/\(scheme)/">
        <script type="text/javascript">
        window.location.href = "/repository/executor/documentation/\(scheme)/";
        </script>
        </head>
        <body>
            <p>If you are not redirected automatically, follow this <a href="/repository/executor/documentation/\(
                scheme
            )/">Link</a>.</p>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }

    func test_generate_index_file_for_documentations() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorDefault(indexFileContent: "")
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: doccarchives
        )

        // THEN
        let expected = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body>
        <h2>Documentations</h2>
        <ul><li><a href=\"/ExecutionCore/documentation/executioncore\">ExecutionCore</a></li>
        <li><a href=\"/XcodeBuild/documentation/xcodebuild\">XcodeBuild</a></li>
        <li><a href=\"/executor/documentation/executor\">executor</a></li></ul>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }

    func test_generate_index_file_for_documentations_when_hosting_path_not_empty() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorDefault(indexFileContent: "")
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: "repository/executor"
        )

        // THEN
        let expected = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body>
        <h2>Documentations</h2>
        <ul><li><a href=\"/repository/executor/ExecutionCore/documentation/executioncore\">ExecutionCore</a></li>
        <li><a href=\"/repository/executor/XcodeBuild/documentation/xcodebuild\">XcodeBuild</a></li>
        <li><a href=\"/repository/executor/executor/documentation/executor\">executor</a></li></ul>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }
}
