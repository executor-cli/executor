import Foundation
import Testing

struct FixtureCopyTests {
    @Test
    func calculatorCopiesOnlyUnsignedProjectInputs() throws {
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? manager.removeItem(at: root) }
        let source = root.appending(path: "Xcode/Calculator")
        let inputs = [
            "Calculator.xcodeproj/project.pbxproj",
            "CalculatorApp/App.swift",
            "CalculatorKit/Library.swift",
            "CalculatorKitTests/Tests.swift"
        ]
        let localFiles = [
            ".env", "fastlane-copy.json", "app.log", ".deploy/archive.ipa",
            ".DerivedData/build", "profiles/signing.mobileprovision"
        ]
        for path in inputs + localFiles {
            let file = source.appending(path: path)
            let folder = file.deletingLastPathComponent()
            try manager.createDirectory(at: folder, withIntermediateDirectories: true)
            try "fixture".write(to: file, atomically: true, encoding: .utf8)
        }

        let fixture = try Fixture("Xcode/Calculator", fixturesRoot: root)
        defer { try? manager.removeItem(at: fixture.directory.deletingLastPathComponent()) }

        for path in inputs {
            #expect(fixture.contents(path) == "fixture")
        }
        for path in localFiles {
            #expect(!fixture.fileExists(path))
            #expect(manager.fileExists(atPath: source.appending(path: path).path))
        }
    }
}
