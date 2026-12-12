import CommandLineKit
import ExecutorCore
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

    private let log: ServiceLog
    private let output: @Sendable (CommandRunner.Command) async throws -> Data

    init(
        verbose: Bool,
        log: ServiceLog = ServiceLog(),
        output: @escaping @Sendable (CommandRunner.Command) async throws -> Data = {
            try await CommandRunner.run($0).stdout
        }
    ) {
        self.verbose = verbose
        self.log = log
        self.output = output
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
        log.debug("[destination] Reading runner version")
        do {
            let data = try await output(command)
            log.debug("[destination] Read runner version")
            return CommandOutputHandlerString().handleOutput(data)
        } catch {
            log.error("[destination] Failed to read runner version")
            throw error
        }
    }

    private func decode<Model: Decodable & Sendable>(
        _ type: Model.Type,
        from command: CommandRunner.Command
    ) async throws -> Model {
        log.debug("[destination] Querying simulator inventory")
        do {
            let data = try await output(command)
            let result = try CommandOutputHandlerCodable(type: type).handleOutput(data)
            log.debug("[destination] Loaded simulator inventory")
            return result
        } catch {
            log.error("[destination] Failed to load simulator inventory")
            throw error
        }
    }
}
