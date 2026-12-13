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
    /// - Parameter validationRetries: Extra attempts for transient preflight failures.
    /// - Returns: An object conforming to `AltToolOperation`.
    public static func make(
        directory: AbsolutePath = .currentWorkingDirectory,
        verbose: Bool = false,
        validationRetries: UInt = 0
    ) -> any ITuneTransporter {
        ITuneTransporterDefault(directory: directory, verbose: verbose, validationRetries: validationRetries)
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
public protocol ITuneTransporter: AppTransporter, AppValidator {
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
    private struct ValidationFailure: LocalizedError {
        let errorDescription: String?
        let isTransient: Bool

        static func transient(_ output: String) -> Bool {
            let text = output.lowercased()
            let rejection = ["itms-", "invalid signature", "missing launch screen", "iris-code : 90870"]
            guard !rejection.contains(where: { text.contains($0) }) else { return false }

            return [
                "timed out", "connection reset", "network connection was lost",
                "nsurlerrordomain code=-1001", "nsurlerrordomain code=-1005",
                "request timeout", "connection timeout", "gateway timeout", "service unavailable",
                "bad gateway", "http 502", "http 503", "http 504"
            ].contains { text.contains($0) }
        }
    }

    static func stream(
        _ arguments: [String],
        environment: [String: String] = [:],
        secrets: [String],
        verbose: Bool,
        validationRetries: UInt = 0
    ) async throws {
        let command = try await altoolCommand(arguments, environment: environment, verbose: verbose)
        echo(command, hiding: secrets, verbose: verbose)
        guard arguments.first == "--validate-app" else {
            _ = try await CommandRunner.run(command, outputHandler: .default)
            return
        }

        var retries: UInt = 0
        while true {
            try Task.checkCancellation()
            do {
                return try await validate(command, secrets: secrets)
            } catch let failure as ValidationFailure
                where retries < validationRetries && failure.isTransient {
                let delay = UInt64(1) << min(retries, 5)
                retries += 1
                print(
                    "Transient altool validation failure. Retry \(retries)/\(validationRetries) in \(delay)s."
                )
                try await Task.sleep(nanoseconds: delay * 1_000_000_000)
            }
        }
    }

    private static func validate(_ command: CommandRunner.Command, secrets: [String]) async throws {
        /// Redact complete streams before printing or truncating validation output.
        func clean(_ data: Data) -> String {
            DeploymentDiagnostic.redacted(String(decoding: data, as: UTF8.self), secrets: secrets)
        }
        do {
            let result = try await CommandRunner.run(command)
            let output = clean(result.stdout)
            if !output.isEmpty {
                print(output)
            }
        } catch let CommandError.nonZeroExit(result) {
            var message = "altool exit \(result.exitCode)"
            let stderr = clean(result.stderr)
            let stdout = clean(result.stdout)
            for (label, text) in [("stderr", stderr), ("stdout", stdout)] {
                guard !text.isEmpty else { continue }

                let detail = text.count > 1_950 ? "\(text.prefix(975))\n[…]\n\(text.suffix(975))" : text
                message += "\n\(label): \(detail)"
            }
            throw ValidationFailure(
                errorDescription: message,
                isTransient: ValidationFailure.transient(stderr + "\n" + stdout)
            )
        }
    }

    static func decode<Model: Decodable & Sendable>(
        _ arguments: [String],
        as type: Model.Type,
        secrets: [String],
        verbose: Bool
    ) async throws -> Model {
        let command = try await altoolCommand(arguments, verbose: verbose)
        echo(command, hiding: secrets, verbose: verbose)
        let result = try await CommandRunner.run(command)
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

    private static func echo(_ command: CommandRunner.Command, hiding secrets: [String], verbose: Bool) {
        guard verbose else { return }

        let line = secrets
            .filter { !$0.isEmpty }
            .reduce(command.commandLine) { $0.replacingOccurrences(of: $1, with: "***") }
        print(line)
    }
}
