import CommandLineKit
import DestinationDevices
import ExecutorCore
import Foundation

/// A factory for creating instances that conform to the `AltToolOperation` protocol.
///
/// This allows encapsulated creation of operations that interact with Apple’s `altool` for uploading apps and
/// hosted content.
public enum ITuneTransporterFactory: Sendable {
    /// Creates a new instance of `AltToolOperation`.
    ///
    /// - Parameter verbose: A Boolean value indicating whether the operation should output verbose logs.
    /// Defaults to `false`.
    /// - Returns: An object conforming to `AltToolOperation`.
    public static func make(
        directory: AbsolutePath = .currentWorkingDirectory,
        verbose: Bool = false
    ) -> any ITuneTransporter {
        ITuneTransporterDefault(directory: directory, verbose: verbose)
    }

    /// Creates a new instance of `AltToolOperation` that use `AppleDeveloperAPI`.
    ///
    /// - Parameter verbose: A Boolean value indicating whether the operation should output verbose logs.
    /// Defaults to `false`.
    /// - Returns: An object conforming to `AltToolOperation`.
    public static func makeAppleDeveloperAPI(
        directory: AbsolutePath = .currentWorkingDirectory,
        verbose: Bool = false
    ) -> any ITuneTransporter {
        ITuneTransporterAppleDeveloperAPI(directory: directory, verbose: verbose)
    }
}

/// A protocol defining operations for interacting with Apple's transport tools (`altool`)
/// to upload applications and hosted content to App Store Connect.
public protocol ITuneTransporter: Sendable {
    /// Uploads an application binary to App Store Connect using the specified credentials and platform.
    ///
    /// - Parameters:
    ///   - file: The absolute path to the `.ipa` or `.pkg` file to upload.
    ///   - platform: The platform the app targets (e.g., iOS, macOS).
    ///   - auth: The authentication information used for the upload (e.g., API key or credentials).
    ///   - callback: A closure that receives output or status messages from the operation.
    /// - Throws: An error if the upload fails.
    func altoolUploadApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth
    ) async throws

    /// Validates an app archive using Apple’s `altool`.
    ///
    /// This function is typically used to verify the integrity and readiness of an `.ipa` or `.pkg` file
    /// before submission to App Store Connect.
    ///
    /// - Parameters:
    ///   - file: The absolute path to the app file to validate (e.g., `.ipa` or `.pkg`).
    ///   - platform: The platform for which the app is being validated (e.g., `.iOS`, `.macOS`).
    ///   - auth: The authentication credentials containing the API key and issuer ID.
    /// - Throws: An error if the validation fails.
    func altoolValidateApp(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth,
        buildNumber: String,
        marketingVersion: String
    ) async throws

    /// Uploads hosted content (such as App Store-hosted assets) to App Store Connect.
    ///
    /// - Parameters:
    ///   - file: The absolute path to the file being uploaded.
    ///   - platform: The target platform (e.g., iOS, macOS) for the hosted content.
    ///   - auth: The Xcode authentication credentials containing API key and issuer information.
    ///   - bundleID: The bundle identifier of the application.
    ///   - appleID: The Apple ID of the application.
    ///   - ascPublicID: The App Store Connect public ID of the provider.
    ///   - buildNumber: The build number associated with this version of the content.
    ///   - tag: A custom tag to associate with the uploaded content.
    ///   - sku: The SKU identifier of the app.
    ///   - callback: A closure called with a response message string upon completion.
    /// - Throws: An error if the upload process fails.
    func uploadHostedContent(
        file: AbsolutePath,
        platform: Platform,
        auth: XcodeAuth,
        bundleID: String,
        appleID: String,
        ascPublicID: String,
        buildNumber: String,
        tag: String,
        sku: String
    ) async throws

    /// Retrieves a list of applications from App Store Connect.
    ///
    /// - Parameter auth: The authentication credentials used to authorize the request.
    /// - Returns: A `ListAppModel` containing information about the available applications.
    /// - Throws: An error if the request fails.
    func listApplications(
        auth: XcodeAuth
    ) async throws -> ListAppModel

    /// Retrieves a list of providers (teams or organizations) from App Store Connect.
    ///
    /// - Parameter auth: The authentication credentials used to authorize the request.
    /// - Returns: A `ListProvider` containing the list of available providers.
    /// - Throws: An error if the request fails.
    func altoolListProviders(
        auth: XcodeAuth
    ) async throws -> ListProvider
}

extension ITuneTransporter where Self == ITuneTransporterDefault {
    static func `default`(
        directory: AbsolutePath = .currentWorkingDirectory,
        verbose: Bool = false
    ) -> any ITuneTransporter {
        ITuneTransporterDefault(directory: directory, verbose: verbose)
    }
}

/// Runs `altool`, resolved through `xcrun -f altool`, with the credentials hidden from the verbose echo.
enum AltoolRunner {
    static func stream(
        _ arguments: [String],
        environment: [String: String] = [:],
        secrets: [String],
        verbose: Bool
    ) async throws {
        let command = try await altoolCommand(arguments, environment: environment, verbose: verbose)
        // Wait for the exit status before printing. Streaming raw chunks can expose credentials
        // or print a generic failure before the associated stderr diagnostic.
        let result = try await run(command, secrets: secrets, verbose: verbose)
        let output = DeploymentDiagnostic.redacted(
            String(decoding: result.stdout, as: UTF8.self),
            secrets: secrets
        )
        if !output.isEmpty {
            print(output)
        }
    }

    static func decode<Model: Decodable & Sendable>(
        _ arguments: [String],
        as type: Model.Type,
        secrets: [String],
        verbose: Bool
    ) async throws -> Model {
        let command = try await altoolCommand(arguments, verbose: verbose)
        let result = try await run(command, secrets: secrets, verbose: verbose)
        return try CommandOutputHandlerCodable(type: type).handleOutput(result.stdout)
    }

    private static func altoolCommand(
        _ arguments: [String],
        environment: [String: String] = [:],
        verbose: Bool
    ) async throws -> CommandRunner.Command {
        let altool = try await CommandRunner.output(
            of: .init("/usr/bin/xcrun", arguments: ["-f", "altool"]),
            verbose: verbose
        )
        return CommandRunner.Command(
            altool,
            arguments: verbose ? arguments + ["--verbose"] : arguments,
            environment: environment
        )
    }

    private static func run(
        _ command: CommandRunner.Command,
        secrets: [String],
        verbose: Bool
    ) async throws -> CommandResult {
        if verbose {
            print(DeploymentDiagnostic.redacted(command.commandLine, secrets: secrets))
        }
        do {
            return try await CommandRunner.run(command)
        } catch let CommandError.nonZeroExit(result) {
            throw AltoolFailure(status: "exit \(result.exitCode)", result: result, secrets: secrets)
        } catch let CommandError.uncaughtSignal(signal, result) {
            throw AltoolFailure(status: "signal \(signal)", result: result, secrets: secrets)
        }
    }
}
