import Foundation

/// A single shallow snapshot. All reads use blob IDs from the same tree.
struct GitSigningAssetStore: SigningAssetStore {
    private let git: any GitRunning
    private let blobs: [String: String]

    init(
        git: any GitRunning,
        repository: String,
        branch: String,
        teamID: String,
        accessToken: String
    ) throws {
        guard let url = URLComponents(string: repository), url.scheme == "https",
              let host = url.host, !host.isEmpty, url.path.count > 1,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil,
              !repository.contains("\\"), !repository.contains(where: { $0.isWhitespace || $0.isNewline })
        else { throw GitAssetError.repository }
        guard !teamID.isEmpty, teamID.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) })
        else { throw GitAssetError.team }
        guard !accessToken.isEmpty, !accessToken.contains(where: { $0.isWhitespace || $0.asciiValue == 0 })
        else { throw GitAssetError.credentials }
        guard !branch.isEmpty, !branch.hasPrefix("-"), !branch.contains("\0"),
              (try? git.run(["check-ref-format", "refs/heads/" + branch], accessToken: nil)) != nil
        else { throw GitAssetError.ref }

        self.git = git
        _ = try git.run([
            "-c", "credential.helper=", "-c", "http.followRedirects=false",
            "-c", "http.lowSpeedLimit=1", "-c", "http.lowSpeedTime=60",
            "clone", "--bare", "--template=", "--no-tags", "--depth=1", "--single-branch",
            "--branch", branch, "--", repository, "snapshot.git"
        ], accessToken: accessToken)
        let head = try git.run(["--git-dir=snapshot.git", "symbolic-ref", "HEAD"], accessToken: nil)
        guard head == Data("refs/heads/\(branch)\n".utf8) else { throw GitAssetError.ref }

        let roots = ["\(teamID)/certs/", "\(teamID)/profiles/"]
        let tree = try git.run(
            ["--git-dir=snapshot.git", "ls-tree", "-rz", "HEAD", "--"] + roots,
            accessToken: nil
        )
        self.blobs = try Self.index(tree, roots: roots)
    }

    func keys() async throws -> [String] {
        blobs.keys.sorted()
    }

    func read(_ key: String) async throws -> Data {
        guard let id = blobs[key] else { throw GitAssetError.object }

        let data = try git.run(["--git-dir=snapshot.git", "cat-file", "blob", id], accessToken: nil)
        guard !data.isEmpty, !data.starts(with: "version https://git-lfs.github.com/spec/".utf8)
        else { throw GitAssetError.object }

        return data
    }

    private static func index(_ tree: Data, roots: [String]) throws -> [String: String] {
        var index: [String: String] = [:]
        var seen = Set<String>()
        for record in tree.split(separator: UInt8(0)) {
            guard let text = String(data: record, encoding: .utf8), let tab = text.firstIndex(of: "\t")
            else { throw GitAssetError.object }

            let metadata = text[..<tab].split(separator: " ")
            let path = String(text[text.index(after: tab)...])
            let components = path.split(separator: "/", omittingEmptySubsequences: false)
            guard metadata.count == 3, ["100644", "100755"].contains(String(metadata[0])),
                  metadata[1] == "blob", [40, 64].contains(metadata[2].count),
                  metadata[2].allSatisfy(\.isHexDigit),
                  roots.contains(where: { path.hasPrefix($0) }),
                  !components.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }),
                  !path.contains("\\"), path.rangeOfCharacter(from: .controlCharacters) == nil,
                  seen.insert(path.lowercased()).inserted
            else { throw GitAssetError.object }

            let suffix = (path as NSString).pathExtension.lowercased()
            let allowed = path.hasPrefix(roots[0]) ? ["cer", "p12"] : ["mobileprovision", "provisionprofile"]
            if allowed.contains(suffix) {
                index[path] = String(metadata[2])
            }
        }
        return index
    }
}
