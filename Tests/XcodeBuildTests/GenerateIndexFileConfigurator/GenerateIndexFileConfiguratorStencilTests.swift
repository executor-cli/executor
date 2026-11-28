import ExecutorCore
import Path
import XCTest
@testable import XcodeBuild

private final class PrinterMock: Printer, @unchecked Sendable {
    var printCallsCount = 0
    var printReceivedInvocations: [String] = []

    func print(_ string: String) {
        printCallsCount += 1
        printReceivedInvocations.append(string)
    }
}

final class GenerateIndexFileConfiguratorStencilTests: XCTestCase {
    func test_generate_index_file_for_documentation() throws {
        // GIVEN
        let scheme = "executor"
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorStencil(
            indexFileContent: "",
            printer: PrinterMock()
        )
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentation(
            doccarchive: doccarchive,
            hostingBasePath: nil
        )

        // THEN
        let expected = """
        <!doctype html>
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
        <p>If you are not redirected automatically, follow this <a href="/documentation/\(scheme
        )/">Link</a>.</p>
        </body>
        </html>
        """

        XCTAssertEqual(content.indexFileContent.minified, expected.minified)
    }

    func test_generate_index_file_for_documentation_when_hosting_path_not_empty() throws {
        // GIVEN
        let scheme = "executor"
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorStencil(
            indexFileContent: "",
            printer: PrinterMock()
        )
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentation(
            doccarchive: doccarchive,
            hostingBasePath: "/repository/executor"
        )

        // THEN
        let expected = """
        <!doctype html>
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

        XCTAssertEqual(content.indexFileContent.minified, expected.minified)
    }

    func test_generate_index_file_for_documentations() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorStencil(
            indexFileContent: "",
            printer: PrinterMock()
        )
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: nil
        )

        // THEN
        let expected = html(
            header: multiDocsHeader()
        ) {
            """
            <div class="doc-container">
                <h2>Documentations</h2>
                <ul class="doc-list">
                    <li><a href="/ExecutionCore/documentation/executioncore">ExecutionCore</a></li>
                    <li><a href="/XcodeBuild/documentation/xcodebuild">XcodeBuild</a></li>
                    <li><a href="/executor/documentation/executor">executor</a></li>
                </ul>
            </div>
            """
        }

        XCTAssertEqual(content.indexFileContent.minified, expected.minified)
    }

    func test_generate_index_file_for_documentations_when_hosting_path_not_empty() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let generateIndexFileConfigurator = GenerateIndexFileConfiguratorStencil(
            indexFileContent: "",
            printer: PrinterMock()
        )
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let content = generateIndexFileConfigurator.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: "repository/executor"
        )

        // THEN
        let expected = html(
            header: multiDocsHeader()
        ) {
            """
            <div class="doc-container">
                <h2>Documentations</h2>
                <ul class="doc-list">
                    <li><a href="/repository/executor/ExecutionCore/documentation/executioncore">ExecutionCore</a></li>
                    <li><a href="/repository/executor/XcodeBuild/documentation/xcodebuild">XcodeBuild</a></li>
                    <li><a href="/repository/executor/executor/documentation/executor">executor</a></li>
                </ul>
            </div>
            """
        }

        XCTAssertEqual(
            content.indexFileContent.minified,
            expected.minified
        )
    }

    private func multiDocsHeader() -> String {
        """
            <head>
                <meta charset="UTF-8" />
                <meta name="viewport" content="width=device-width, initial-scale=1.0" />
                <title>Developer Documentations</title>
                <link
                    href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.2/dist/css/bootstrap.min.css"
                    rel="stylesheet"
                />
                <style>
                    body {
                        background-color: #f5f5f7;
                        font-family:
                            -apple-system, BlinkMacSystemFont, "SF Pro Display",
                            "Segoe UI", Roboto, sans-serif;
                        transition: background-color 0.3s ease;
                    }
                    .doc-container {
                        max-width: 980px;
                        margin: 60px auto;
                        padding: 0 20px;
                    }
                    h2 {
                        font-size: 48px;
                        font-weight: 600;
                        color: #1d1d1f;
                        margin-bottom: 40px;
                        letter-spacing: -0.5px;
                        transition: color 0.3s ease;
                    }
                    .doc-list {
                        list-style: none;
                        padding: 0;
                    }
                    .doc-list li {
                        margin-bottom: 12px;
                    }
                    .doc-list a {
                        display: block;
                        padding: 20px 24px;
                        background: white;
                        border-radius: 12px;
                        text-decoration: none;
                        color: #0071e3;
                        font-size: 17px;
                        font-weight: 400;
                        transition: all 0.3s ease;
                        box-shadow: 0 2px 8px rgba(0, 0, 0, 0.08);
                        position: relative;
                    }
                    .doc-list a:hover {
                        box-shadow: 0 4px 16px rgba(0, 0, 0, 0.12);
                        transform: translateY(-2px);
                        color: #0077ed;
                    }
                    .doc-list a::after {
                        content: "›";
                        position: absolute;
                        right: 24px;
                        font-size: 24px;
                        font-weight: 300;
                        transition: transform 0.3s ease;
                    }
                    .doc-list a:hover::after {
                        transform: translateX(4px);
                    }
                    /* Dark mode styles */
                    @media (prefers-color-scheme: dark) {
                        body {
                            background-color: #000000;
                        }
                        h2 {
                            color: #f5f5f7;
                        }
                        .doc-list a {
                            background: #1d1d1f;
                            color: #2997ff;
                            box-shadow: 0 2px 8px rgba(0, 0, 0, 0.3);
                        }
                        .doc-list a:hover {
                            background: #2d2d2f;
                            box-shadow: 0 4px 16px rgba(0, 0, 0, 0.5);
                            color: #409cff;
                        }
                    }
                </style>
            </head>
        """
    }

    private func html(header: String, withContent content: () -> String) -> String {
        """
        <!doctype html>
        <html lang="en">
            \(header)
            <body>
                \(content())
            </body>
        </html>
        """
    }
}
