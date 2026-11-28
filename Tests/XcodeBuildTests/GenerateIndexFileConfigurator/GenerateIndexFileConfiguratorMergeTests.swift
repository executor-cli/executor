import Path
import XCTest
@testable import XcodeBuild

final class GenerateIndexFileConfiguratorMergeTests: XCTestCase {
    func test_generate_index_file_for_documentation() throws {
        // GIVEN
        let scheme = "executor"
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorMerge(indexFileContent: "")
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
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorMerge(indexFileContent: "")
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

    func test_generate_index_file_for_documentations_redirects_to_documentation_root() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorMerge(indexFileContent: "")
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
        <title>Redirecting...</title>
        <meta http-equiv="refresh" content="0; url=/documentation/">
        <script type="text/javascript">
        window.location.href = "/documentation/";
        </script>
        </head>
        <body>
            <p>If you are not redirected automatically, follow this <a href="/documentation/">Link</a>.</p>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }

    func test_generate_index_file_for_documentations_when_hosting_path_not_empty() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorMerge(indexFileContent: "")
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
        <title>Redirecting...</title>
        <meta http-equiv="refresh" content="0; url=/repository/executor/documentation/">
        <script type="text/javascript">
        window.location.href = "/repository/executor/documentation/";
        </script>
        </head>
        <body>
            <p>If you are not redirected automatically, follow this <a href="/repository/executor/documentation/">Link</a>.</p>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent, expected)
    }

    func test_generate_index_file_for_documentations_ignores_archive_names() throws {
        // GIVEN
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorMerge(indexFileContent: "")
        let singleArchive = try [AbsolutePath(validating: "/path/to/executor.doccarchive")]
        let multipleArchives = try ["executor", "ExecutionCore", "XcodeBuild"]
            .map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let singleContent = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: singleArchive
        )
        let multipleContent = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: multipleArchives
        )

        // THEN — merge always redirects to /documentation/ regardless of archive count
        XCTAssertEqual(singleContent.indexFileContent, multipleContent.indexFileContent)
    }
}
