import Foundation

/// A protocol for configuring environment variables used in a build or runtime environment.
///
/// Conforming types must implement methods to manage environment variable key-value pairs and build the final
/// environment configuration.
public protocol EnvironmentConfigurator: Thenable {
    /// A dictionary representing the environment variables, where the key is the variable name and the value
    /// is its associated value.
    var environments: [String: String] { get set }

    /// Builds and returns the final environment configuration as a dictionary.
    ///
    /// - Throws: An error if building the environment fails.
    /// - Returns: A dictionary of environment variable key-value pairs.
    func buildEnvironments() throws -> [String: String]

    /// Sets a value for a specified environment variable key.
    ///
    /// - Parameters:
    ///   - value: The value to set for the environment variable.
    ///   - key: The key representing the environment variable.
    /// - Returns: The updated instance of `Self` for chaining.
    func setEnvironmentValue(_ value: String, forKey key: String) -> Self

    /// Sets a value for a specified `EnvironmentConfiguratorKey`.
    ///
    /// - Parameters:
    ///   - value: The value to set for the environment variable.
    ///   - key: The key representing the environment variable in `EnvironmentConfiguratorKey`.
    /// - Returns: The updated instance of `Self` for chaining.
    func setEnvironmentValue(_ value: String, forConfiguratorKey key: EnvironmentConfiguratorKey) -> Self
}

/// A protocol extension that allows configuration of environment variables.
///
/// This extension provides methods to set environment values using either a `String` key or an
/// `EnvironmentConfiguratorKey`, and to build a dictionary of environment variables.
extension EnvironmentConfigurator {
    /// Sets the value for a given environment variable key.
    ///
    /// This method allows you to assign a value to an environment variable identified by a string key.
    ///
    /// - Parameters:
    ///   - value: The value to set for the environment variable.
    ///   - key: The key associated with the environment variable.
    ///
    /// - Returns: The current instance (`self`) for method chaining.
    public func setEnvironmentValue(_ value: String, forKey key: String) -> Self {
        then {
            $0.environments[key] = value
        }
    }

    /// Sets the value for a given environment variable key using an `EnvironmentConfiguratorKey`.
    ///
    /// This method allows you to assign a value to an environment variable identified by a key of type
    /// `EnvironmentConfiguratorKey`.
    ///
    /// - Parameters:
    ///   - value: The value to set for the environment variable.
    ///   - key: The `EnvironmentConfiguratorKey` associated with the environment variable.
    ///
    /// - Returns: The current instance (`self`) for method chaining.
    public func setEnvironmentValue(
        _ value: String,
        forConfiguratorKey key: EnvironmentConfiguratorKey
    ) -> Self {
        then {
            $0.environments[key.rawValue] = value
        }
    }

    /// Builds the final dictionary of environment variables.
    ///
    /// This method compiles the environment variables stored in the instance into a dictionary where the keys
    /// are `String` values and the values are environment variable values.
    ///
    /// - Throws: If there is an error constructing the dictionary, an error will be thrown.
    ///
    /// - Returns: A dictionary of environment variable key-value pairs.
    public func buildEnvironments() throws -> [String: String] {
        environments
    }
}

/// A struct representing a key used to configure environment variables.
///
/// Each `EnvironmentConfiguratorKey` holds a string value representing the environment variable key.
public struct EnvironmentConfiguratorKey: RawRepresentable {
    /// The raw string value of the key.
    public let rawValue: String

    /// Initializes an `EnvironmentConfiguratorKey` with a raw string value.
    ///
    /// - Parameter rawValue: The string value for the key.
    public init(rawValue: RawValue) {
        self.rawValue = rawValue
    }
}

extension EnvironmentConfiguratorKey {
    /// A key representing the `OTHER_SWIFT_FLAGS` environment variable.
    public static let otherSwiftFlags = EnvironmentConfiguratorKey(rawValue: "OTHER_SWIFT_FLAGS")
}
