import Foundation
import Testing
@testable import DeployKit

struct StringExtensionsTests {
    private static let samplePEM = """
    -----BEGIN PRIVATE KEY-----
    MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQg
    -----END PRIVATE KEY-----
    """

    @Test
    func convertPEMToStringWithoudHeaderAndFooter_shouldReturnOnlyThePrivateKey() {
        let result = Self.samplePEM.privateKeyContent()

        #expect(result == "MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQg")
    }

    @Test
    func privateKeyContent_givenMultiLineKey_shouldJoinAllLines() {
        let pem = """
        -----BEGIN PRIVATE KEY-----
        MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEH
        BHkwdwIBAQQgdKJKb5dBxbJY
        -----END PRIVATE KEY-----
        """

        let result = pem.privateKeyContent()

        #expect(result == "MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQgdKJKb5dBxbJY")
    }

    @Test
    func privateKeyContent_givenEmptyString_shouldReturnEmptyString() {
        let result = "".privateKeyContent()

        #expect(result == "")
    }

    @Test
    func privateKeyContent_givenOnlyHeaders_shouldReturnEmptyString() {
        let pem = """
        -----BEGIN PRIVATE KEY-----
        -----END PRIVATE KEY-----
        """

        let result = pem.privateKeyContent()

        #expect(result == "")
    }

    @Test
    func privateKeyContent_givenContentWithoutHeaders_shouldReturnContent() {
        let rawKey = "MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEH"

        let result = rawKey.privateKeyContent()

        #expect(result == rawKey)
    }

    @Test
    func privateKeyContent_givenExtraWhitespace_shouldStripAll() {
        let pem = "  -----BEGIN PRIVATE KEY-----  \n  ABC123  \n  -----END PRIVATE KEY-----  "

        let result = pem.privateKeyContent()

        #expect(result == "ABC123")
    }
}
