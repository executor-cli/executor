import Path
@testable import XcodeBuild

final class FilterDoccArchivesUseCaseMock: FilterDoccArchivesUseCase, @unchecked Sendable {
    // MARK: - filter

    var filterCallsCount = 0
    var filterCalled: Bool {
        filterCallsCount > 0
    }

    var filterReceivedArguments: (archives: [AbsolutePath], products: [String], excludeSchemes: [String])?
    var filterReceivedInvocations: [
        (archives: [AbsolutePath], products: [String], excludeSchemes: [String])
    ] =
        []
    var filterReturnValue: [AbsolutePath] = []
    var filterClosure: (([AbsolutePath], [String], [String]) -> [AbsolutePath])?

    func filter(
        archives: [AbsolutePath],
        products: [String],
        excludingSchemes excludeSchemes: [String]
    ) -> [AbsolutePath] {
        filterCallsCount += 1
        filterReceivedArguments = (archives, products, excludeSchemes)
        filterReceivedInvocations.append((archives, products, excludeSchemes))
        return filterClosure.map { $0(archives, products, excludeSchemes) } ?? filterReturnValue
    }
}
