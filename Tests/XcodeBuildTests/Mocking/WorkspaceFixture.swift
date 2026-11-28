import Foundation
@testable import XcodeBuild

extension Workspace {
    static func fixture(
        name: String = "",
        schemes: [Scheme] = []
    ) -> Workspace {
        Workspace(name: name, schemes: schemes)
    }
}
