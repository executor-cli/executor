import ExecutorCore
import Foundation
import SwiftPackageDescription
@testable import XcodeBuild

final class SPMCommandMock: SPMCommand, @unchecked Sendable {
    // MARK: - dumpPackage

    var dumpPackageThrowableError: Error?
    var dumpPackageCallsCount = 0
    var dumpPackageReceivedPath: AbsolutePath?
    var dumpPackageReturnValue: SwiftPackageModel = .fixture()

    func dumpPackage(spmPath path: AbsolutePath) throws -> SwiftPackageModel {
        if let error = dumpPackageThrowableError {
            throw error
        }
        dumpPackageCallsCount += 1
        dumpPackageReceivedPath = path
        return dumpPackageReturnValue
    }
}

extension SwiftPackageModel {
    static func fixture(productNames: [String] = []) -> SwiftPackageModel {
        let products = productNames.map { name in
            """
            {"name":"\(name)","targets":[],"type":{"library":["automatic"]}}
            """
        }.joined(separator: ",")
        let json = """
        {
            "dependencies": [],
            "name": "TestPackage",
            "packageKind": {"root": ["."]},
            "platforms": [],
            "products": [\(products)],
            "targets": [],
            "toolsVersion": {"_version": "5.5"}
        }
        """
        // swiftlint:disable:next force_try
        return try! JSONDecoder().decode(SwiftPackageModel.self, from: Data(json.utf8))
    }
}
