import Foundation

public enum TestReportType: String {
    case swift
    case xcode
}

public enum TestReportFormat: String, Sendable {
    case junit
}
