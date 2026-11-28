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

final class GenerateIndexFileConfiguratorMultiPlatformTests: XCTestCase {
    private var printer: PrinterMock!
    private var sut: GenerateIndexFileConfiguratorMultiPlatform!

    override func setUp() {
        super.setUp()
        printer = PrinterMock()
        sut = GenerateIndexFileConfiguratorMultiPlatform(indexFileContent: "", printer: printer)
    }

    override func tearDown() {
        printer = nil
        sut = nil
        super.tearDown()
    }

    // MARK: - generateIndexForDocumentation

    func test_generateIndexForDocumentation_without_hostingBasePath() throws {
        // GIVEN
        let scheme = "executor"
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let result = sut.generateIndexForDocumentation(doccarchive: doccarchive, hostingBasePath: nil)

        // THEN
        let expected = singleDocHTML(url: "/documentation/\(scheme)/")
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentation_with_hostingBasePath() throws {
        // GIVEN
        let scheme = "executor"
        let hostingBasePath = "/repository/executor"
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let result = sut.generateIndexForDocumentation(
            doccarchive: doccarchive,
            hostingBasePath: hostingBasePath
        )

        // THEN
        let expected = singleDocHTML(url: "\(hostingBasePath)/documentation/\(scheme)/")
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentation_adds_leading_slash_to_hostingBasePath() throws {
        // GIVEN – hostingBasePath has no leading slash
        let scheme = "executor"
        let doccarchive = try AbsolutePath(validating: "/path/to/\(scheme).doccarchive")

        // WHEN
        let result = sut.generateIndexForDocumentation(
            doccarchive: doccarchive,
            hostingBasePath: "repository/executor"
        )

        // THEN – leading slash is added automatically
        let expected = singleDocHTML(url: "/repository/executor/documentation/\(scheme)/")
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentation_uses_lowercase_name() throws {
        // GIVEN – archive name is mixed-case
        let doccarchive = try AbsolutePath(validating: "/path/to/MyLibrary.doccarchive")

        // WHEN
        let result = sut.generateIndexForDocumentation(doccarchive: doccarchive, hostingBasePath: nil)

        // THEN – URL uses lowercase
        let expected = singleDocHTML(url: "/documentation/mylibrary/")
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentation_does_not_mutate_original() throws {
        // GIVEN
        let doccarchive = try AbsolutePath(validating: "/path/to/executor.doccarchive")

        // WHEN
        _ = sut.generateIndexForDocumentation(doccarchive: doccarchive, hostingBasePath: nil)

        // THEN – original instance is unchanged
        XCTAssertEqual(sut.indexFileContent, "")
    }

    // MARK: - generateIndexForDocumentations

    func test_generateIndexForDocumentations_without_hostingBasePath() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let result = sut.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: nil
        )

        // THEN – sorted alphabetically, URLs use /documentation/{lowercased}
        let expected = multiDocsHTML {
            """
            <li><a href="/documentation/executioncore">ExecutionCore</a></li>
            <li><a href="/documentation/xcodebuild">XcodeBuild</a></li>
            <li><a href="/documentation/executor">executor</a></li>
            """
        }
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentations_with_hostingBasePath() throws {
        // GIVEN
        let schemes = ["executor", "ExecutionCore", "XcodeBuild"]
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let result = sut.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: "repository/executor"
        )

        // THEN – leading slash added, base path prepended to each URL
        let expected = multiDocsHTML {
            """
            <li><a href="/repository/executor/documentation/executioncore">ExecutionCore</a></li>
            <li><a href="/repository/executor/documentation/xcodebuild">XcodeBuild</a></li>
            <li><a href="/repository/executor/documentation/executor">executor</a></li>
            """
        }
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentations_sorts_alphabetically() throws {
        // GIVEN – intentionally unsorted input
        let schemes = ["ZModule", "AModule", "MModule"]
        let doccarchives = try schemes.map { try AbsolutePath(validating: "/path/to/\($0).doccarchive") }

        // WHEN
        let result = sut.generateIndexForDocumentations(
            doccArchives: doccarchives,
            hostingBasePath: nil
        )

        // THEN – output order is AModule, MModule, ZModule
        let expected = multiDocsHTML {
            """
            <li><a href="/documentation/amodule">AModule</a></li>
            <li><a href="/documentation/mmodule">MModule</a></li>
            <li><a href="/documentation/zmodule">ZModule</a></li>
            """
        }
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentations_with_empty_archives() {
        // GIVEN
        // WHEN
        let result = sut.generateIndexForDocumentations(doccArchives: [], hostingBasePath: nil)

        // THEN – renders with an empty list
        let expected = multiDocsHTML { "" }
        XCTAssertEqual(result.indexFileContent.minified, expected.minified)
    }

    func test_generateIndexForDocumentations_does_not_mutate_original() throws {
        // GIVEN
        let doccarchives = try [AbsolutePath(validating: "/path/to/executor.doccarchive")]

        // WHEN
        _ = sut.generateIndexForDocumentations(doccArchives: doccarchives, hostingBasePath: nil)

        // THEN
        XCTAssertEqual(sut.indexFileContent, "")
    }

    // MARK: - Template helpers

    private func singleDocHTML(url: String) -> String {
        """
        <!doctype html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Redirecting...</title>
        <meta http-equiv="refresh" content="0; url=\(url)">
        <script type="text/javascript">
        window.location.href = "\(url)";
        </script>
        </head>
        <body>
        <p>If you are not redirected automatically, follow this <a href="\(url)">Link</a>.</p>
        </body>
        </html>
        """
    }

    private func multiDocsHTML(withListItems content: () -> String) -> String {
        """
        <!doctype html>
        <html lang="en">
            \(multiDocsHeader())
            <body>
                <div class="doc-container">
                    <h2>Documentations</h2>
                    <ul class="doc-list">
                        \(content())
                    </ul>
                </div>
            </body>
        </html>
        """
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
}
