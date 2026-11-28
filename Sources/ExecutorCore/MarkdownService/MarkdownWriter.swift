import Foundation

public enum MarkdownService: Sendable {
    public protocol Writer: Sendable {
        func makeTitle(_ title: String) -> Self
        func makeSubtitle(_ subtitle: String) -> Self
        func makeTitle(_ title: String, type: TitleType) -> Self
        func makeList(_ items: [String], type: ListType) -> Self
        func makeText(_ text: String) -> Self
        func makeLineBreak(count: Int) -> Self
        func makeLink(label: String, url: String) -> Self
        func makeDate(_ date: String) -> Self
        func makeWhiteSpace() -> Self
        func build() -> String
        func make() -> Self
    }

    public enum TitleType: String, Sendable {
        case title
        case title2
        case title3

        var value: String {
            switch self {
            case .title: "#"
            case .title2: "##"
            case .title3: "###"
            }
        }
    }

    public enum ListType: String, Sendable {
        case star
        case list

        var value: String {
            switch self {
            case .star: "*"
            case .list: "-"
            }
        }
    }

    public enum Factory {
        public static func makeDefault() -> any Writer {
            WriterDefault()
        }
    }

    struct WriterDefault: Writer, Sendable {
        private let content: [String]

        init(content: [String] = []) {
            self.content = content
        }

        func makeTitle(_ title: String) -> Self {
            makeTitle(title, type: .title)
        }

        func makeSubtitle(_ subtitle: String) -> Self {
            makeTitle(subtitle, type: .title2)
        }

        func makeTitle(_ title: String, type: MarkdownService.TitleType) -> Self {
            let copy = content + ["\(type.value) \(title)"]
            return WriterDefault(content: copy)
        }

        func makeList(_ items: [String], type: ListType) -> Self {
            let copy = content + items.map { "\(type.value) \($0)\n" }
            return WriterDefault(content: copy)
        }

        func makeText(_ text: String) -> Self {
            let copy = content + [text]
            return WriterDefault(content: copy)
        }

        func makeLineBreak(count: Int) -> Self {
            let copy = content + (0 ... count).map { _ in "\n" }
            return WriterDefault(content: copy)
        }

        func makeLink(label: String, url: String) -> Self {
            let copy = content + ["[\(label)](\(url))"]
            return WriterDefault(content: copy)
        }

        func makeDate(_ date: String) -> Self {
            let copy = content + ["(\(date))"]
            return WriterDefault(content: copy)
        }

        func makeWhiteSpace() -> Self {
            let copy = content + [" "]
            return WriterDefault(content: copy)
        }

        func build() -> String {
            content.joined(separator: "")
        }

        func make() -> Self {
            Self()
        }
    }
}

extension MarkdownService.Writer {
    /// Creates a single line break in the markdown output
    /// - Returns: The markdown writer instance for method chaining
    public func makeLineBreak() -> Self {
        makeLineBreak(count: 1)
    }

    /// Creates an unordered list with default list type
    /// - Parameter items: Array of list item strings
    /// - Returns: The markdown writer instance for method chaining
    public func makeList(_ items: [String]) -> Self {
        makeList(items, type: .list)
    }
}
