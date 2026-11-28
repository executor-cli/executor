@preconcurrency import ExecutorCore

struct ArchiveServicePkg: ArchiveService {
    private let verbose: Bool

    init(verbose: Bool) {
        self.verbose = verbose
    }

    func archive(_ source: Path.AbsolutePath, into destination: Path.AbsolutePath, named: String) throws {}

    func unarchive(_ source: Path.AbsolutePath, named: String) throws {}
}
