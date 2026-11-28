import Foundation

/// A protocol that configures and builds command-line arguments.
///
/// Types conforming to this protocol can manage and construct a list of arguments, allowing key-value
/// configuration.
public protocol ArgumentConfigurator: Thenable {
    /// The list of command-line arguments.
    var arguments: [String] { get set }

    /// Builds and returns the configured arguments.
    ///
    /// - Returns: An array of configured command-line arguments.
    /// - Throws: An error if the arguments cannot be built.
    func build() throws -> [String]

    /// Sets a value for a specified key in the argument list.
    ///
    /// - Parameters:
    ///   - value: The value to set.
    ///   - key: The key associated with the value.
    /// - Returns: The current instance of `ArgumentConfigurator`.
    func setValue(_ value: String, forKey key: String) -> Self

    /// Sets a key in the argument list.
    ///
    /// - Parameter key: The key to set.
    /// - Returns: The current instance of `ArgumentConfigurator`.
    func setKey(_ key: String) -> Self

    /// Sets a value for a specified configurator key.
    ///
    /// - Parameters:
    ///   - value: The value to set.
    ///   - key: The configurator key to associate with the value.
    /// - Returns: The current instance of `ArgumentConfigurator`.
    func setValue(_ value: String, forConfiguratorKey key: ArgumentConfiguratorKey) -> Self

    /// Sets a configurator key in the argument list.
    ///
    /// - Parameter key: The configurator key to set.
    /// - Returns: The current instance of `ArgumentConfigurator`.
    func setConfiguratorKey(_ key: ArgumentConfiguratorKey) -> Self
}

/// Extension to `ArgumentConfigurator` that provides utility methods for managing command-line arguments.
extension ArgumentConfigurator {
    /// Sets a key-value pair for the argument configuration.
    ///
    /// Adds both a key and its associated value to the `arguments` array.
    ///
    /// - Parameters:
    ///   - value: The value to associate with the key.
    ///   - key: The key for the argument.
    /// - Returns: The updated `ArgumentConfigurator` instance for method chaining.
    ///
    /// - Example:
    ///   ```swift
    ///   configurator.setValue("Debug", forKey: "-configuration")
    ///   ```
    public func setValue(_ value: String, forKey key: String) -> Self {
        then {
            $0.arguments.append(key)
            $0.arguments.append(value)
        }
    }

    /// Sets a key for the argument configuration.
    ///
    /// Adds a key (without a value) to the `arguments` array.
    ///
    /// - Parameters:
    ///   - key: The key for the argument.
    /// - Returns: The updated `ArgumentConfigurator` instance for method chaining.
    ///
    /// - Example:
    ///   ```swift
    ///   configurator.setKey("-verbose")
    ///   ```
    public func setKey(_ key: String) -> Self {
        then {
            $0.arguments.append(key)
        }
    }

    /// Builds and returns the complete list of arguments.
    ///
    /// Finalizes the argument configuration and returns the array of arguments.
    ///
    /// - Returns: An array of strings representing the arguments.
    /// - Throws: Any errors that may occur during the argument construction.
    ///
    /// - Example:
    ///   ```swift
    ///   let args = try configurator.build()
    ///   ```
    public func build() throws -> [String] {
        arguments
    }

    /// Sets a key-value pair for the argument configuration using an `ArgumentConfiguratorKey`.
    ///
    /// Adds both a configurator key and its associated value to the `arguments` array.
    ///
    /// - Parameters:
    ///   - value: The value to associate with the key.
    ///   - key: The configurator key for the argument.
    /// - Returns: The updated `ArgumentConfigurator` instance for method chaining.
    ///
    /// - Example:
    ///   ```swift
    ///   configurator.setValue("true", forConfiguratorKey: .otherSwiftFlags)
    ///   ```
    public func setValue(_ value: String, forConfiguratorKey key: ArgumentConfiguratorKey) -> Self {
        setValue(value, forKey: key.rawValue)
    }

    /// Sets a configurator key for the argument configuration.
    ///
    /// Adds a configurator key (without a value) to the `arguments` array.
    ///
    /// - Parameters:
    ///   - key: The configurator key for the argument.
    /// - Returns: The updated `ArgumentConfigurator` instance for method chaining.
    ///
    /// - Example:
    ///   ```swift
    ///   configurator.setConfiguratorKey(.otherSwiftFlags)
    ///   ```
    public func setConfiguratorKey(_ key: ArgumentConfiguratorKey) -> Self {
        setKey(key.rawValue)
    }
}

/// A struct representing a key used in argument configuration.
///
/// This type is used to define raw string-based keys for configuring command-line arguments.
public struct ArgumentConfiguratorKey: RawRepresentable {
    /// The raw string value of the key.
    public let rawValue: String

    /// Initializes an `ArgumentConfiguratorKey` with a raw string value.
    ///
    /// - Parameter rawValue: The raw string value to represent the key.
    public init(rawValue: RawValue) {
        self.rawValue = rawValue
    }
}

extension ArgumentConfiguratorKey {
    /// A predefined key for specifying Swift compiler flags.
    public static let otherSwiftFlags = ArgumentConfiguratorKey(rawValue: "OTHER_SWIFT_FLAGS")
}
