import Path
import XCTest
@testable import XcodeBuild

class AbsolutePath_ExtensionsTests: XCTestCase {
    func test_schemes() throws {
        // GIVEN
        let filePath =
            try AbsolutePath(
                validating: "/Users/amine/Developer/gitlab/design-system-kit/Sources/DesignSystem/Documentation.docc"
            )

        // WHEN
        let scheme = filePath.schemeName

        // THEN
        XCTAssertEqual(scheme, "DesignSystem")
    }
}
