import Foundation
import Testing

/// Commands that need no project: version, completion, and `--help` of every command.
@Suite(.enabled(if: Integration.isEnabled))
struct GeneralCommandsTests {
    @Test
    func versionIsTheReleasedVersion() throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["--version"])
        let version = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(result.status == 0, "\(result.output)")
        #expect(
            version.range(of: #"^\d+\.\d+\.\d+(-[0-9A-Za-z.]+)?$"#, options: .regularExpression) != nil,
            "\(version)"
        )
        #expect(result.output == version + "\n")
        if let expected = Integration.expectedVersion {
            #expect(version == expected)
        }
    }

    @Test
    func versionIsOnlyAFlagAtTheRoot() throws {
        let fixture = try Fixture("SPM/Calculator")
        let help = try fixture.executor(["--help"])
        #expect(help.status == 0)
        #expect(help.output.contains("--version"))
        #expect(!Self.subcommands(in: help.output).contains("version"))
        for arguments in [["version"], ["version", "--verbose"]] {
            let removed = try fixture.executor(arguments)
            #expect(removed.status != 0)
        }

        let deploy = try fixture.executor(["deploy", "version", "--help"])
        #expect(deploy.status == 0)
        #expect(deploy.output.contains("new-build-number"))
    }

    @Test(arguments: ["zsh", "bash", "fish"])
    func completionScript(shell: String) throws {
        let fixture = try Fixture("SPM/Calculator")
        let result = try fixture.executor(["completion", shell])
        #expect(result.status == 0, "\(result.output)")
        #expect(result.output.contains("executor"))
        #expect(result.output.contains("xcodebuild"))
    }

    /// Walks the whole command tree, so a new command is covered (and a broken parser caught) for free.
    @Test
    func everyCommandPrintsItsHelp() throws {
        let fixture = try Fixture("SPM/Calculator")
        var pending: [[String]] = [[]]
        var visited = 0
        while let command = pending.popLast() {
            let result = try fixture.executor(command + ["--help"])
            #expect(result.status == 0, "executor \(command.joined(separator: " ")) --help\n\(result.output)")
            visited += 1
            // `swift test --help` is forwarded to SwiftPM: do not walk its subcommands.
            guard result.output.contains("USAGE: executor") else { continue }

            pending += Self.subcommands(in: result.output).map { command + [$0] }
        }
        #expect(visited > 40, "only \(visited) commands found")
    }

    private static func subcommands(in help: String) -> [String] {
        guard let section = help.components(separatedBy: "SUBCOMMANDS:").dropFirst().first else { return [] }

        return section.split(separator: "\n").compactMap { line in
            guard line.hasPrefix("  "), !line.hasPrefix("   "),
                  let name = line.split(separator: " ").first else {
                return nil
            }

            return name == "help" || name == "See" ? nil : String(name)
        }
    }
}
