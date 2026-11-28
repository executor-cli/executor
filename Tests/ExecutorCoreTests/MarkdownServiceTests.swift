import Testing
@testable import ExecutorCore

struct MarkdownServiceTests {
    @Test
    func makeText_appendsRawStringVerbatim() {
        let result = MarkdownService.Factory.makeDefault()
            .makeText("| File | Change |\n|---|---|\n")
            .build()

        #expect(result == "| File | Change |\n|---|---|\n")
    }

    @Test
    func makeText_composesWithOtherBuilders() {
        let result = MarkdownService.Factory.makeDefault()
            .makeTitle("Title", type: .title2)
            .makeLineBreak(count: 1)
            .makeText("raw-markdown-block")
            .build()

        #expect(result.hasPrefix("## Title"))
        #expect(result.hasSuffix("raw-markdown-block"))
    }
}
