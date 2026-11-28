import Foundation
import Path
import Testing
@testable import SecurityKit

struct AbsolutePathAddExtensionTests {
    @Test
    func example() throws {
        // GIVEN
        let path: AbsolutePath = try AbsolutePath(validating: "/path/to/file")

        // WHEN
        let result = try path.addExtension("enc")

        // THEN
        #expect(result.pathString == "/path/to/file.enc")
    }

    @Test
    func removeExtension_givenMatchingExtension_shouldStripIt() throws {
        // GIVEN
        let path: AbsolutePath = try AbsolutePath(validating: "/path/to/file.enc")

        // WHEN
        let result = try path.removeExtension("enc")

        // THEN
        #expect(result.pathString == "/path/to/file")
    }

    @Test
    func removeExtension_givenPathWithoutExtension_shouldThrowNotFoundExtension() throws {
        // GIVEN
        let path: AbsolutePath = try AbsolutePath(validating: "/path/to/file")

        // WHEN / THEN
        #expect(throws: AbsolutePathError.self) {
            _ = try path.removeExtension("enc")
        }
    }

    @Test
    func removeExtension_givenMismatchedExtension_shouldThrowExtensionNotEqual() throws {
        // GIVEN
        let path: AbsolutePath = try AbsolutePath(validating: "/path/to/file.txt")

        // WHEN / THEN
        do {
            _ = try path.removeExtension("enc")
            Issue.record("Expected removeExtension to throw extensionNotEqual")
        } catch {
            if let error = error as? AbsolutePathError {
                #expect(error.code == .extensionNotEqual)
            } else {
                Issue.record(error)
            }
        }
    }
}
