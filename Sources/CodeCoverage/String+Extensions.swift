import Foundation

extension String {
    func isExcludedFromSearch(pattern: String) -> Bool {
        range(of: pattern, options: .regularExpression) == nil
    }
}
