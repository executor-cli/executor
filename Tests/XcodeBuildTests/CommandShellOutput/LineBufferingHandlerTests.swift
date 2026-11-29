import Foundation
import Testing
@testable import XcodeBuild

struct LineBufferingHandlerTests {
    private func run(
        _ chunks: [String],
        stream: OutputStreamKind = .standardOutput
    ) throws -> OutputLineHandlerMock {
        let mock = OutputLineHandlerMock()
        let pipeline = OutputLinePipeline(next: mock)
        let handler = pipeline.handler(for: stream)
        for chunk in chunks {
            try handler.handle(Data(chunk.utf8))
        }
        handler.end()
        pipeline.handler(for: .standardError).end()
        return mock
    }

    @Test
    func lineSplitAcrossChunksIsDeliveredWhole() throws {
        let mock = try run(["/tmp/A.swift:3:5: err", "or: cannot conv", "ert\nnext line\n"])
        #expect(mock.lines == ["/tmp/A.swift:3:5: error: cannot convert", "next line"])
    }

    @Test
    func lastLineWithoutNewlineIsFlushedAtEnd() throws {
        let mock = try run(["first\nsecond"])
        #expect(mock.lines == ["first", "second"])
    }

    @Test
    func crlfAndEmptyLinesAreKept() throws {
        let mock = try run(["a\r\n\r\nb\r\n"])
        #expect(mock.lines == ["a", "", "b"])
    }

    @Test
    func multiByteCharacterSplitAcrossChunks() throws {
        let bytes = Array("✔ Test passed\n".utf8)
        let mock = OutputLineHandlerMock()
        let pipeline = OutputLinePipeline(next: mock)
        let handler = pipeline.handler(for: .standardOutput)
        try handler.handle(Data(bytes[0 ..< 1]))
        try handler.handle(Data(bytes[1...]))
        #expect(mock.lines == ["✔ Test passed"])
    }

    @Test
    func endIsForwardedOnceAfterBothStreams() throws {
        let mock = OutputLineHandlerMock()
        let pipeline = OutputLinePipeline(next: mock)
        let output = pipeline.handler(for: .standardOutput)
        let error = pipeline.handler(for: .standardError)
        try error.handle(Data("warning\n".utf8))
        output.end()
        #expect(mock.endCallsCount == 0)
        error.end()
        #expect(mock.endCallsCount == 1)
        #expect(mock.received.map(\.stream) == [.standardError])
    }
}
