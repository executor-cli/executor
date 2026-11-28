import Foundation

public enum EnableFeature: Equatable {
    case enable
    case disable

    public var isEnabled: Bool {
        switch self {
        case .enable: true
        case .disable: false
        }
    }

    public init(value: Bool) {
        self = value ? .enable : .disable
    }
}
