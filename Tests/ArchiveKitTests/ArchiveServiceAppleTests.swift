#if os(macOS)
import Foundation
import Path
import Testing
@testable import ArchiveKit

struct ArchiveServiceAppleTests {
    @Test(arguments: ["1.0.0", "build"])
    func archiveKeepsTheWholeName(named: String) throws {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "archive-apple-\(UUID().uuidString)")
        let source = root.appending(path: "content")
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data("payload".utf8).write(to: source.appending(path: "file.txt"))

        try ArchiveServiceApple().archive(
            AbsolutePath(validating: source.path),
            into: AbsolutePath(validating: root.path),
            named: named
        )

        #expect(FileManager.default.fileExists(atPath: root.appending(path: "\(named).aar").path))

        try ArchiveServiceApple().unarchive(AbsolutePath(validating: root.path), named: named)
        let restored = root.appending(path: named).appending(path: "file.txt")
        #expect(try String(contentsOf: restored, encoding: .utf8) == "payload")
    }
}
#endif
