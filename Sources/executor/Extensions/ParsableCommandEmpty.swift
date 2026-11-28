import ArgumentParser
import CommandLineKit

protocol ParsableCommandEmpty: AsyncParsableCommand {
    func run() async throws
}

extension ParsableCommandEmpty {
    func run() async throws {
        throw ExecutorError("This command line is not implemented")
    }
}
