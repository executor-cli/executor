import CommandLineKit
import Foundation

enum DeviceTypeQuery: String {
    case devices
    case deviceTypes = "devicetypes"
    case runtimes
    case pairs
}

protocol DevicesService: Sendable {
    func fetchDeviceList(arguments: [String]) async throws -> DeviceList
    func fetchDevices(arguments: [String], onlyAvailable available: Bool) async throws -> Devices
    func getRunnerOsVersion() async throws -> String
}

struct DevicesServiceDefault: DevicesService {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func fetchDeviceList(arguments: [String]) async throws -> DeviceList {
        var lintArguments = [
            "simctl",
            "list",
            "--json"
        ]

        if verbose {
            lintArguments.append("-v")
        }

        if !arguments.isEmpty {
            lintArguments += arguments
        }

        return try await decode(DeviceList.self, from: .init("/usr/bin/xcrun", arguments: lintArguments))
    }

    func fetchDevices(arguments: [String], onlyAvailable available: Bool) async throws -> Devices {
        var lintArguments = [
            "simctl",
            "list",
            "devices",
            "--json"
        ]

        if available {
            lintArguments.append("available")
        }

        if verbose {
            lintArguments.append("-v")
        }

        if !arguments.isEmpty {
            lintArguments += arguments
        }

        return try await decode(Devices.self, from: .init("/usr/bin/xcrun", arguments: lintArguments))
    }

    func getRunnerOsVersion() async throws -> String {
        let command = CommandRunner.Command("/usr/bin/sw_vers", arguments: ["--productVersion"])
        echo(command)
        let result = try await CommandRunner.run(command)
        return CommandOutputHandlerString().handleOutput(result.stdout)
    }

    private func decode<Model: Decodable & Sendable>(
        _ type: Model.Type,
        from command: CommandRunner.Command
    ) async throws -> Model {
        echo(command)
        let result = try await CommandRunner.run(command)
        return try CommandOutputHandlerCodable(type: type).handleOutput(result.stdout)
    }

    private func echo(_ command: CommandRunner.Command) {
        guard verbose else { return }

        print(([command.executable] + command.arguments).joined(separator: " "))
    }
}
