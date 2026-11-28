import ExecutorCore
import Foundation

protocol MatchDryRunPrinter: Sendable {
    func report(certs: DryRunReport?, profiles: DryRunReport?)
}

extension MatchDryRunPrinter where Self == MatchDryRunPrinterDefault {
    static var `default`: MatchDryRunPrinter {
        MatchDryRunPrinterDefault()
    }
}

struct MatchDryRunPrinterDefault: MatchDryRunPrinter {
    func report(certs: DryRunReport?, profiles: DryRunReport?) {
        print("Dry-run: no certificates were imported and no profiles were installed.")
        if let certs {
            printReport(certs)
        }
        if let profiles {
            printReport(profiles)
        }
        let total = (certs?.localFiles.count ?? 0) + (profiles?.localFiles.count ?? 0)
        print("\nTotal: \(total) file(s) fetched.")
    }

    private func printReport(_ report: DryRunReport) {
        let title = report.kind.rawValue.capitalized
        let patternLabel = report.pattern ?? "(server-side filtering, no client regex)"
        print("\n\(title) — pattern: \(patternLabel)")

        print("  Matched (\(report.matched.count)):")
        if report.matched.isEmpty {
            print("    (none)")
        } else {
            let pairs = zip(report.matched, report.localFiles).sorted { $0.0 < $1.0 }
            for (key, local) in pairs {
                print("    - \(key)")
                if report.kind == .profiles {
                    let dest = AbsolutePath.xcodeProfilesDirectory.appending(component: local.basename)
                    print("      → would install at: \(dest.pathString)")
                }
            }
            // Handle the edge case where matched.count != localFiles.count (shouldn't happen,
            // but stay defensive).
            if report.matched.count > report.localFiles.count {
                let extras = Array(report.matched.dropFirst(report.localFiles.count)).sorted()
                extras.forEach { print("    - \($0)") }
            }
            if report.kind == .certificates {
                print("    (each would be imported into the user's default keychain)")
            }
        }

        if report.pattern != nil {
            print("  Unmatched (\(report.unmatched.count)):")
            if report.unmatched.isEmpty {
                print("    (none)")
            } else {
                report.unmatched.sorted().forEach { print("    - \($0)") }
            }
        }
    }
}
