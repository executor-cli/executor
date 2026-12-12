import ArgumentParser
import DestinationDevices
import XcodeBuild

struct Destination: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "destination",
        abstract: "Test swift code using custom cli.",
        discussion: "",
        subcommands: [
            SimulatorRunner.self,
            DevicesRunner.self,
            RuntimeRunner.self
        ],
        defaultSubcommand: SimulatorRunner.self
    )
}

private struct SimulatorRunner: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "simulator",
        abstract: "Fetch the first available device.",
        discussion: "This will print the id of the first available simulator. This result will be used when you will run the test."
    )

    @Option(
        help: """
        The device type, default is iPhone
        """
    )
    var platform: Platform = .iOS

    @OptionGroup
    var destinationPlatform: DestinationPlatformOptions

    func run() async throws {
        let log = DestinationLog.make()
        let destinationSimulator = DestinationDevicesFactory.makeDestinationSimulator(log: log)
        let destinationDevice = DestinationDevicesFactory.makePlatformDestinationUseCase(
            destinationSimulator: destinationSimulator
        )

        let deviceName = destinationPlatform.deviceName.map { DeviceName(rawValue: $0) }

        let id = try await destinationDevice.destination(
            forPlatform: platform,
            deviceName: deviceName?.map { $0 },
            runtimeName: destinationPlatform.runtimeName
        )
        // Print the simulator that was picked, not the (often omitted) filters.
        let names: (device: String, runtime: String)? = if id.hasPrefix("id=") {
            try await DestinationDevicesFactory.makeDestinationDevices(log: log)
                .simulatorNames(udid: String(id.dropFirst(3)))
        } else {
            nil
        }
        let printer = DestinationDevicesFactory.makeDestinationPrinter(type: .table)()
        printer.print(
            id: id,
            deviceName: names?.device ?? destinationPlatform.deviceName,
            runtimeName: names?.runtime ?? destinationPlatform.runtimeName
        )
    }
}

private struct DevicesRunner: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "device",
        abstract: "Fetch devices.",
        discussion: ""
    )

    @Option(
        help: """
        The product family, default is iPhone
        """
    )
    var family: ProductFamily = .iPhone

    @Flag(
        help: """
        Fetch all devices
        """
    )
    var all: Bool = false

    @Flag(
        help: "The verbose output"
    )
    var verbose: Bool = false

    func run() async throws {
        let destinationSimulator = DestinationDevicesFactory.makeDestinationDevices(
            log: DestinationLog.make(verbose: verbose)
        )
        let printer = DestinationDevicesFactory.makeDestinationPrinter(type: .table)()
        if all {
            let result = try await destinationSimulator.getDevices(productFamily: family)
            printer.print(devicesTypes: result)
        } else {
            let result = try await destinationSimulator.getFirstDevice(productFamily: family)
            printer.print(devicesTypes: [result])
        }
    }
}

private struct RuntimeRunner: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "runtime",
        abstract: "Get all available runtime versions.",
        discussion: ""
    )

    @Option(
        help: """
        The product family, default is iPhone.
        The possible solution is appleTV, appleVision, appleWatch, iPad, iPhone, macOS
        """
    )
    var family: ProductFamily = .iPhone

    @Flag(
        help: """
        Fetch all devices
        """
    )
    var all: Bool = false

    @Flag(
        help: "The verbose output"
    )
    var verbose: Bool = false

    func run() async throws {
        let destinationDevice = DestinationDevicesFactory.makeDestinationDevices(
            verbose: verbose,
            log: DestinationLog.make(verbose: verbose)
        )
        let printer = DestinationDevicesFactory.makeDestinationPrinter(type: .table)()

        if all {
            let runtimes = try await destinationDevice.getRuntimes()
            printer.print(runtimes: runtimes, family: family, takeDevice: 5)
        } else {
            let runtimes = try await destinationDevice.getRuntimes(productFamily: family)
            printer.print(runtimes: runtimes, family: family, takeDevice: 5)
        }
    }
}

extension Platform: ExpressibleByArgument {}
