@testable import DestinationDevices

final class RuntimeFilterRuleUseCaseMock: RuntimeFilterRuleUseCase, @unchecked Sendable {
    // MARK: - filter

    var filterCallsCount = 0
    var filterCalled: Bool {
        filterCallsCount > 0
    }

    var filterReceivedArguments: (runtime: Runtime, version: String)?
    var filterReceivedInvocations: [(runtime: Runtime, version: String)] = []
    var filterReturnValue: Bool = true
    var filterClosure: ((Runtime, String) -> Bool)?

    func filter(runtime: Runtime, version: String) -> Bool {
        filterCallsCount += 1
        filterReceivedArguments = (runtime, version)
        filterReceivedInvocations.append((runtime, version))
        return filterClosure.map { $0(runtime, version) } ?? filterReturnValue
    }
}
