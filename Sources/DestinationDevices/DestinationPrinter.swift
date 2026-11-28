import ExecutorCore
import Foundation
import TextTable

/// Renders simulator destination information (devices, runtimes) to an output surface.
public protocol DestinationPrinter {
    /// Prints a single destination entry by ID, device name, and runtime.
    func print(id: String, deviceName: String?, runtimeName: String?)
    /// Prints a list of device types.
    func print(devicesTypes: [DeviceType])
    /// Prints available runtimes for a product family, taking up to `takeDevice` entries.
    func print(runtimes: [Runtime], family: ProductFamily, takeDevice: Int)
}

/// Available output styles for destination printers.
public enum DestinationPrinterType {
    /// Tabular layout.
    case table
}

/// Closure that produces a `DestinationPrinter` on demand.
public typealias DestinationPrinterFactory = @Sendable () -> DestinationPrinter

struct DestinationPrinterTable: DestinationPrinter {
    func print(id: String, deviceName: String?, runtimeName: String?) {
        let components = id.split(separator: "=").map(String.init)

        struct DeviceID {
            let id: String?
            let usage: String
            let deviceName: String?, runtimeName: String?
        }

        let table = TextTable<DeviceID> {
            [
                Column("Id" <- $0.id ?? "N/A"),
                Column("Usage" <- $0.usage),
                Column("Device Name" <- $0.deviceName ?? "N/A"),
                Column("Runtime Name" <- $0.runtimeName ?? "N/A")
            ]
        }

        let device = DeviceID(
            id: components.last,
            usage: id,
            deviceName: deviceName,
            runtimeName: runtimeName
        )

        table.print([device], style: Style.psql)
    }

    func print(devicesTypes: [DeviceType]) {
        let table = TextTable<DeviceType> {
            [
                Column("Family" <- $0.productFamily.rawValue),
                Column("Name" <- $0.name),
                Column("Identifier" <- $0.identifier),
                Column("Min Runtime Version" <- $0.minRuntimeVersionString),
                Column("Max Runtime Version" <- $0.maxRuntimeVersionString)
            ]
        }

        table.print(devicesTypes, style: Style.psql)
    }

    func print(runtimes: [Runtime], family: ProductFamily, takeDevice: Int) {
        let table = TextTable<Runtime> {
            [
                Column("Name" <- $0.name),
                Column("Identifier" <- $0.identifier),
                Column("Platform" <- $0.platform),
                Column("Available" <- $0.isAvailable),
                Column(
                    "Device Types" <- $0.supportedDeviceTypes
                        .filter { $0.productFamily == family }.map(\.name)
                        .prefix(takeDevice)
                        .joined(separator: ", ")
                )
            ]
        }
        table.print(runtimes, style: Style.psql)
    }

    static func make() -> DestinationPrinterTable {
        DestinationPrinterTable()
    }
}
