@testable import DestinationDevices

final class DestinationRuntimesMock: DestinationRuntimes, @unchecked Sendable {
    // MARK: - getRuntimeIdentifier

    var getRuntimeIdentifierThrowableError: Error?
    var getRuntimeIdentifierCallsCount = 0
    var getRuntimeIdentifierCalled: Bool {
        getRuntimeIdentifierCallsCount > 0
    }

    var getRuntimeIdentifierReceivedArguments: (productFamily: ProductFamily, version: String?)?
    var getRuntimeIdentifierReceivedInvocations: [(productFamily: ProductFamily, version: String?)] = []
    var getRuntimeIdentifierReturnValue: String!
    var getRuntimeIdentifierClosure: ((ProductFamily, String?) throws -> String)?

    func getRuntimeIdentifier(
        forProductFamily productFamily: ProductFamily,
        version: String?
    ) throws -> String {
        if let error = getRuntimeIdentifierThrowableError {
            throw error
        }
        getRuntimeIdentifierCallsCount += 1
        getRuntimeIdentifierReceivedArguments = (productFamily, version)
        getRuntimeIdentifierReceivedInvocations.append((productFamily, version))
        return try getRuntimeIdentifierClosure
            .map { try $0(productFamily, version) } ?? getRuntimeIdentifierReturnValue
    }

    // MARK: - getFirstRuntimeIdentifier

    var getFirstRuntimeIdentifierThrowableError: Error?
    var getFirstRuntimeIdentifierCallsCount = 0
    var getFirstRuntimeIdentifierCalled: Bool {
        getFirstRuntimeIdentifierCallsCount > 0
    }

    var getFirstRuntimeIdentifierReceivedProductFamily: ProductFamily?
    var getFirstRuntimeIdentifierReceivedInvocations: [ProductFamily] = []
    var getFirstRuntimeIdentifierReturnValue: String!
    var getFirstRuntimeIdentifierClosure: ((ProductFamily) throws -> String)?

    func getFirstRuntimeIdentifier(forProductFamily productFamily: ProductFamily) throws -> String {
        if let error = getFirstRuntimeIdentifierThrowableError {
            throw error
        }
        getFirstRuntimeIdentifierCallsCount += 1
        getFirstRuntimeIdentifierReceivedProductFamily = productFamily
        getFirstRuntimeIdentifierReceivedInvocations.append(productFamily)
        return try getFirstRuntimeIdentifierClosure
            .map { try $0(productFamily) } ?? getFirstRuntimeIdentifierReturnValue
    }
}
