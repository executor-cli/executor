import ExecutorCore
import Foundation

struct ArchiveServiceLinux: ArchiveService {
    func unarchive(_ source: Path.AbsolutePath, named: String) throws {
        assertionFailure("Need to implement this on Linux")
    }

    func archive(_ source: AbsolutePath, into destination: AbsolutePath, named: String) throws {
        assertionFailure("Need to implement this on Linux")
    }
}
