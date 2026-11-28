import Foundation

extension String {
    package var minified: String {
        components(separatedBy: .newlines).map { $0.trimmingCharacters(in: .whitespaces) }.joined()
    }
}
