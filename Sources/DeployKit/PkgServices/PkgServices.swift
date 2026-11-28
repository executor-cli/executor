import CommandLineKit
@preconcurrency import ExecutorCore
import Foundation

enum PkgServicesError: Error {
    case notFoundSpectl
}

public protocol PkgServices: Sendable {
    func pkgbuild(
        parameters: [String],
        verbose: Bool
    ) async throws

    func productBuild(
        parameters: [String],
        verbose: Bool
    ) async throws

    func spctl(
        exportFile filePath: AbsolutePath,
        verbose: Bool
    ) async throws
}

struct PkgServicesDefault: PkgServices {
    private let fileManager: FileManagerProtocol

    init(fileManager: FileManagerProtocol = FileManager.default) {
        self.fileManager = fileManager
    }

    func pkgbuild(
        parameters: [String],
        verbose: Bool
    ) async throws {
        let result = try await CommandRunner.output(
            of: .init("/usr/bin/pkgbuild", arguments: parameters),
            verbose: verbose
        )

        if verbose {
            print("pkgbuild:")
            print(result)
        }
    }

    func productBuild(
        parameters: [String],
        verbose: Bool = false
    ) async throws {
        let result = try await CommandRunner.output(
            of: .init("/usr/bin/productbuild", arguments: parameters),
            verbose: verbose
        )

        if verbose {
            print("productbuild:")
            print(result)
        }
    }

    func spctl(
        exportFile filePath: AbsolutePath,
        verbose: Bool
    ) async throws {
        guard let spectlPath = fileManager.pathForCLI(withName: "spctl") else {
            throw PkgServicesError.notFoundSpectl
        }

        var arguments = ["--assess"]

        if verbose {
            arguments += ["--verbose"]
        }

        arguments += ["-t", "install", filePath.pathString]

        let result = try await CommandRunner.output(
            of: .init(spectlPath, arguments: arguments),
            verbose: verbose
        )

        if verbose {
            print("spctl operation:")
            print(result)
        }
    }
}
