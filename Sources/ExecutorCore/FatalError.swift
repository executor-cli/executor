import Foundation

/// A protocol that defines the structure for fatal errors.
///
/// `FatalError` extends both the `Error` and `CustomStringConvertible` protocols, providing additional
/// context about the error and suggested next steps for handling it.
public protocol FatalError: Error, CustomStringConvertible {
    /// A string providing context or details about the error.
    ///
    /// This property contains information that helps to understand the cause or the environment
    /// in which the fatal error occurred.
    var context: String { get }

    /// An array of strings representing the next steps for resolving or responding to the error.
    ///
    /// This property provides actionable suggestions or steps that can be taken after the fatal error
    /// occurs to either mitigate its impact or fix the issue.
    var nextSteps: [String] { get }
}
