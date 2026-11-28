import Foundation

public enum ExcludedTarget: Equatable {
    case exact(String)
    case regex(String)

    func matches(string: String) -> Bool {
        switch self {
        case let .exact(needle):
            string == needle
        case let .regex(regex):
            string.range(of: regex, options: .regularExpression) != nil
        }
    }
}
