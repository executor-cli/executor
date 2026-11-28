import ExecutorCore
import Foundation
import PathKit

struct GenerateIndexFileConfiguratorMerge: GenerateIndexFileConfigurator, Thenable {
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
        let url = generateURL(using: "/documentation/", hostingBasePath: hostingBasePath)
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

    func generateURL(using url: String, hostingBasePath: String? = nil) -> String {
        guard let hostingBasePath, !hostingBasePath.isEmpty else { return url }

        var _hostingBasePath = hostingBasePath
        if !hostingBasePath.hasPrefix("/") {
            _hostingBasePath = "/" + hostingBasePath
        }
        return _hostingBasePath + url
    }
}
