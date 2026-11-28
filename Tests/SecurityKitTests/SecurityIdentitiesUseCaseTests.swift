import XCTest
@testable import SecurityKit

final class SecurityIdentitiesUseCaseTests: XCTestCase {
    private var sut: SecurityIdentitiesUseCaseDefault!

    override func setUp() {
        super.setUp()
        sut = SecurityIdentitiesUseCaseDefault()
    }

    override func tearDown() {
        sut = nil
        super.tearDown()
    }

    // MARK: - parseIdentities

    func test_given_valid_output_when_parse_identities_then_return_identities() throws {
        // GIVEN
        let output = """
          1) ABCDEF1234567890ABCDEF1234567890ABCDEF12 "Developer ID Application: John Doe (TEAMID1234)"
          2) 1234567890ABCDEF1234567890ABCDEF1234567890 "Developer ID Installer: John Doe (TEAMID1234)"
             2 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        // No section header → both fall through to `matching` (the default, broader bucket).
        XCTAssertEqual(listing.matching.count, 2)
        XCTAssertTrue(listing.valid.isEmpty)

        XCTAssertEqual(listing.matching[0].index, 1)
        XCTAssertEqual(listing.matching[0].hash, "ABCDEF1234567890ABCDEF1234567890ABCDEF12")
        XCTAssertEqual(listing.matching[0].name, "Developer ID Application: John Doe (TEAMID1234)")

        XCTAssertEqual(listing.matching[1].index, 2)
        XCTAssertEqual(listing.matching[1].hash, "1234567890ABCDEF1234567890ABCDEF1234567890")
        XCTAssertEqual(listing.matching[1].name, "Developer ID Installer: John Doe (TEAMID1234)")
    }

    func test_given_single_identity_when_parse_identities_then_return_one_identity() throws {
        // GIVEN
        let output = """
          1) AAAAAAAAAA1111111111BBBBBBBBBB2222222222 "Apple Distribution: Company Name (TEAM123456)"
             1 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertEqual(listing.matching.count, 1)
        XCTAssertEqual(listing.matching[0].index, 1)
        XCTAssertEqual(listing.matching[0].hash, "AAAAAAAAAA1111111111BBBBBBBBBB2222222222")
        XCTAssertEqual(listing.matching[0].name, "Apple Distribution: Company Name (TEAM123456)")
    }

    func test_given_empty_output_when_parse_identities_then_return_empty_listing() throws {
        // GIVEN
        let output = ""

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertTrue(listing.isEmpty)
    }

    func test_given_output_with_no_valid_lines_when_parse_identities_then_return_empty_listing() throws {
        // GIVEN
        let output = """
             0 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertTrue(listing.isEmpty)
    }

    func test_given_output_with_malformed_lines_when_parse_identities_then_skip_invalid_lines() throws {
        // GIVEN
        let output = """
        This is not a valid line
          1) ABCDEF1234567890ABCDEF1234567890ABCDEF12 "Developer ID Application: John Doe (TEAMID1234)"
        Another invalid line
          invalid) not a number "Some Name"
             1 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertEqual(listing.matching.count, 1)
        XCTAssertEqual(listing.matching[0].index, 1)
        XCTAssertEqual(listing.matching[0].hash, "ABCDEF1234567890ABCDEF1234567890ABCDEF12")
    }

    func test_given_multiple_identities_when_parse_identities_then_preserve_order() throws {
        // GIVEN
        let output = """
          1) AAAA1111BBBB2222CCCC3333DDDD4444EEEE5555 "Developer ID Application: Dev One (TEAM111111)"
          2) FFFF6666GGGG7777HHHH8888IIII9999JJJJ0000 "Developer ID Installer: Dev One (TEAM111111)"
          3) KKKK1111LLLL2222MMMM3333NNNN4444OOOO5555 "Apple Distribution: Dev One (TEAM111111)"
             3 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertEqual(listing.matching.count, 3)
        XCTAssertEqual(listing.matching[0].index, 1)
        XCTAssertEqual(listing.matching[1].index, 2)
        XCTAssertEqual(listing.matching[2].index, 3)
    }

    func test_given_two_section_output_when_parse_identities_then_split_by_section() throws {
        // GIVEN
        // Real-world `security find-identity -p basic <keychain>` output: identities are listed
        // once under "Matching identities" and again under "Valid identities only". Parsing must
        // bucket them — flat collection would double-count (3 certs → 6 lines).
        let output = """
        Policy: Basic X.509

          Matching identities
          1) AAAA1111BBBB2222CCCC3333DDDD4444EEEE5555 "Apple Development: Acme (TEAM1)"
          2) FFFF6666GGGG7777HHHH8888IIII9999JJJJ0000 "Apple Distribution: Acme (TEAM1)"
          3) KKKK1111LLLL2222MMMM3333NNNN4444OOOO5555 "Developer ID Application: Acme (TEAM1)"
             3 identities found

          Valid identities only
          1) AAAA1111BBBB2222CCCC3333DDDD4444EEEE5555 "Apple Development: Acme (TEAM1)"
          2) FFFF6666GGGG7777HHHH8888IIII9999JJJJ0000 "Apple Distribution: Acme (TEAM1)"
             2 valid identities found
        """

        // WHEN
        let listing = try sut.parseIdentities(from: output)

        // THEN
        XCTAssertEqual(listing.matching.count, 3)
        XCTAssertEqual(listing.valid.count, 2)
        XCTAssertEqual(listing.matching.map(\.name), [
            "Apple Development: Acme (TEAM1)",
            "Apple Distribution: Acme (TEAM1)",
            "Developer ID Application: Acme (TEAM1)"
        ])
        XCTAssertEqual(listing.valid.map(\.name), [
            "Apple Development: Acme (TEAM1)",
            "Apple Distribution: Acme (TEAM1)"
        ])
    }
}
