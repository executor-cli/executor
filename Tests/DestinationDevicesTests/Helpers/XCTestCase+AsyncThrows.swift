import XCTest

extension XCTestCase {
    /// `XCTAssertThrowsError` for an `async` expression.
    func assertThrowsAsync(
        _ expression: () async throws -> Void,
        file: StaticString = #filePath,
        line: UInt = #line,
        errorHandler: (any Error) -> Void = { _ in }
    ) async {
        do {
            try await expression()
            XCTFail("Expected an error to be thrown", file: file, line: line)
        } catch {
            errorHandler(error)
        }
    }
}
