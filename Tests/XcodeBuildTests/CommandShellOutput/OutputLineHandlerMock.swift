import Foundation
@testable import XcodeBuild

final class OutputLineHandlerMock: OutputLineHandler {
    private(set) var received: [(lines: [String], stream: OutputStreamKind)] = []
    private(set) var endCallsCount = 0

    var lines: [String] {
        received.flatMap(\.lines)
    }

    func handle(lines: [String], from stream: OutputStreamKind) {
        received.append((lines, stream))
    }

    func end() {
        endCallsCount += 1
    }
}
