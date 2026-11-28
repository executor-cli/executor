import ExecutorCore
import Foundation
import PathKit
import Stencil

struct GenerateIndexFileConfiguratorMultiPlatform: GenerateIndexFileConfigurator, Thenable {
    struct ContentDocumentation {
        let url: String
        let name: String
    }

    let indexFileContent: String

    private let printer: Printer

    init(indexFileContent: String = "", printer: Printer) {
        self.indexFileContent = indexFileContent
        self.printer = printer
    }

    func generateIndexForDocumentation(
        doccarchive: AbsolutePath,
        hostingBasePath: String?
    ) -> Self {
        let name = doccarchive.basenameWithoutExt
        let url = generateURL(using: "/documentation/\(name.lowercased())/", hostingBasePath: hostingBasePath)

        let context = ["url": url]
        let content = generateContent(template: "single-doc.html", context: context)
        return GenerateIndexFileConfiguratorMultiPlatform(
            indexFileContent: content,
            printer: printer
        )
    }

    func generateIndexForDocumentations(
        doccArchives: [AbsolutePath],
        hostingBasePath: String?
    ) -> Self {
        let documentations = doccArchives.map(\.basenameWithoutExt)
            .sorted { $0 < $1 }
            .map {
                ContentDocumentation(
                    url: generateURL(
                        using: "/documentation/\($0.lowercased())",
                        hostingBasePath: hostingBasePath
                    ),
                    name: $0
                )
            }
        let context = ["documentations": documentations]

        let content = generateContent(template: "multi-docs.html", context: context)
        return GenerateIndexFileConfiguratorMultiPlatform(
            indexFileContent: content,
            printer: printer
        )
    }

    private func generateContent(template: String, context: [String: Any]) -> String {
        guard let resourcePath = Bundle.module.resourcePath else {
            printer.print("Not able to load template \(template)")
            return ""
        }

        let environment = Environment(loader: FileSystemLoader(paths: [Path(resourcePath)]))
        do {
            return try environment.renderTemplate(name: template, context: context)
        } catch {
            printer.print("Can't render template \(template): \(error)")
            return ""
        }
    }

    private func generateURL(using url: String, hostingBasePath: String? = nil) -> String {
        guard let hostingBasePath, !hostingBasePath.isEmpty else { return url }

        var _hostingBasePath = hostingBasePath
        if !hostingBasePath.hasPrefix("/") {
            _hostingBasePath = "/" + hostingBasePath
        }
        return _hostingBasePath + url
    }
}
