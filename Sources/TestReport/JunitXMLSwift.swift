import Foundation
import TestifySDK

// articles
// https://bitrise.io/blog/post/code-coverage-for-swift-package-manager-based-apps

public struct JunitXMLSwift: XmlSerializable {
    public var xmlString: String = ""

    private let input: String

    enum JunitXMLSwiftError: Error {
        case data
        case suiteNotFound
    }

    public init(input: String) throws {
        self.input = input
        let decoder = RawTestResultDecoder()
        guard let suite = try decoder.decode(input) else { throw JunitXMLSwiftError.suiteNotFound }

        let encoder = TestResultJunitEncoder()
        let junitData = try encoder.encode(suite)
#if os(Linux)
        self.xmlString = junitData
#else
        var tmp = junitData.split(separator: "\n")
        tmp.remove(at: 0)
        guard let xmlData = tmp.joined(separator: "\n").data(using: .utf8)
        else { throw JunitXMLSwiftError.data }

        let xml = try XMLDocument(data: xmlData)
        self.xmlString = xml.xmlString(options: [.nodePrettyPrint, .nodeCompactEmptyElement])
#endif
    }
}
