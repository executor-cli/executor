import ArgumentParser

struct Completion: AsyncParsableCommand {
    enum Shell: String, ExpressibleByArgument, CaseIterable {
        case zsh
        case bash
        case fish

        var completionShell: CompletionShell {
            switch self {
            case .zsh: .zsh
            case .bash: .bash
            case .fish: .fish
            }
        }
    }

    static let configuration = CommandConfiguration(
        commandName: "completion",
        abstract: "Generate a shell completion script (zsh, bash, fish).",
        discussion: """
        Prints the completion script for the chosen shell to stdout. Pipe the
        output to the appropriate location for your shell, or use
        `mise run install_completion` for a one-shot install.

        Examples:
          executor completion zsh  > "${ZDOTDIR:-$HOME}/.zsh/completions/_executor"
          executor completion bash > "${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/executor"
        """
    )

    @Argument(help: "Target shell (zsh, bash, fish).")
    var shell: Shell

    func run() async throws {
        print(Executor.completionScript(for: shell.completionShell))
    }
}
