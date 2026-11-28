import ExecutorCore
import Foundation
import Path

struct GenerateIndexFileConfiguratorDefault: GenerateIndexFileConfigurator, Thenable {
    let indexFileContent: String

    init(indexFileContent: String = "") {
        self.indexFileContent = indexFileContent
    }

    func generateIndexForDocumentation(
        doccarchive: AbsolutePath,
        hostingBasePath: String? = nil
    ) -> Self {
        let name = doccarchive.basenameWithoutExt
        let url = generateURL(using: "/documentation/\(name.lowercased())/", hostingBasePath: hostingBasePath)
        let indexContent = """
        <!DOCTYPE html>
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

        return Self(indexFileContent: indexContent)
    }

    func generateIndexForDocumentations(
        doccArchives: [AbsolutePath],
        hostingBasePath: String? = nil
    ) -> Self {
        var indexContent = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        </head>
        <body>
        <h2>Documentations</h2>
        <ul>
        """
        indexContent += doccArchives.map(\.basenameWithoutExt)
            .sorted { $0 < $1 }
            .map {
                "<li><a href=\"\(generateURL(using: "/\($0)/documentation/\($0.lowercased())", hostingBasePath: hostingBasePath))\">\($0)</a></li>"
            }
            .joined(separator: "\n")

        indexContent +=
            """
            </ul>
            </body>
            </html>
            """
        return Self(indexFileContent: indexContent)
    }

    func generateURL(using url: String, hostingBasePath: String? = nil) -> String {
        guard let hostingBasePath, !hostingBasePath.isEmpty else { return url }

        var _hostingBasePath = hostingBasePath
        if !hostingBasePath.hasPrefix("/") {
            _hostingBasePath = "/" + hostingBasePath
        }
        return _hostingBasePath + url
    }
}
