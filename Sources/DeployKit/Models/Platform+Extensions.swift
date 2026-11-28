import DestinationDevices

extension Platform {
    /// Specify the platform of the file, or of the host app when using --upload-hosted-content.
    ///
    /// {macos | ios | appletvos | visionos}
    var alToolValue: String {
        switch self {
        case .iOS, .iPadOS, .watchOS:
            "ios"
        case .macOS:
            "macos"
        case .tvOS:
            "appletvos"
        }
    }
}
