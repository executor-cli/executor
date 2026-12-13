import ExecutorCore
import Foundation

/// Runs Git directly. No inherited Git config, prompts or raw stderr in diagnostics.
protocol GitRunning: Sendable {
    func run(_ arguments: [String], accessToken: String?) throws -> Data
}

enum GitAssetError: String, LocalizedError {
    case unavailable = "Git CLI unavailable. Install Git in a standard executable directory."
    case repository = "Expected an HTTPS repository on a Git server without embedded credentials."
    case credentials = "Provide a nonempty read-only Git access token."
    case ref = "Invalid Git branch."
    case fetch = "Git clone failed. Check the HTTPS URL, branch and token read access."
    case object = "Cannot read a valid signing asset from the Git snapshot."
    case team = "Specify a valid signing team with --team-id."
    case unsupported = "Git Match requires the macOS or Linux Git CLI."

    var errorDescription: String? {
        rawValue
    }
}

#if os(macOS) || os(Linux)
struct GitCLI: GitRunning {
    let executable: URL
    let directory: URL

    init(directory: URL, fileManager: any FileManagerProtocol = FileManager.default) throws {
        self.directory = directory
        guard let path = try? fileManager.searchPathForCLI(withName: "git")
        else { throw GitAssetError.unavailable }

        self.executable = URL(fileURLWithPath: path)
        guard (try? run(["--version"])) != nil else { throw GitAssetError.unavailable }
    }

    func run(_ arguments: [String], accessToken: String? = nil) throws -> Data {
        try Task.checkCancellation()
        let process = Process()
        process.executableURL = executable
        process.currentDirectoryURL = directory
        var environment = [
            "PATH": executable.deletingLastPathComponent().path + ":/usr/bin:/bin",
            "GIT_CEILING_DIRECTORIES": directory.deletingLastPathComponent().resolvingSymlinksInPath().path,
            "HOME": directory.path, "GIT_CONFIG_NOSYSTEM": "1", "GIT_CONFIG_GLOBAL": "/dev/null",
            "GIT_TERMINAL_PROMPT": "0", "GIT_ALLOW_PROTOCOL": "https", "LC_ALL": "C"
        ]
        if let accessToken {
            // Git invokes this helper only when the HTTPS remote requests credentials.
            // Neither the script nor the remote URL contains the token.
            let helper = directory.appendingPathComponent("askpass")
            let script = """
            #!/bin/sh
            case "$1" in
              Username*) printf '%s\\n' oauth2 ;;
              Password*) printf '%s\\n' "$MATCH_GIT_ACCESS_TOKEN" ;;
              *) exit 1 ;;
            esac
            """
            try Data(script.utf8).write(to: helper, options: .withoutOverwriting)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: helper.path)
            environment["GIT_ASKPASS"] = helper.path
            environment["MATCH_GIT_ACCESS_TOKEN"] = accessToken
        }
        process.environment = environment
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        let failure = accessToken == nil ? GitAssetError.object : .fetch
        do {
            try process.run()
        } catch {
            throw GitAssetError.unavailable
        }
        defer {
            if process.isRunning {
                process.terminate()
                process.waitUntilExit()
            }
        }
        var result = Data()
        while let chunk = try pipe.fileHandleForReading.read(upToCount: 65_536), !chunk.isEmpty {
            try Task.checkCancellation()
            guard result.count + chunk.count <= 16 * 1_024 * 1_024 else { throw GitAssetError.object }

            result.append(chunk)
        }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw failure }

        return result
    }
}
#endif
