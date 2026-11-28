import ArgumentParser

struct DestinationPlatformOptions: ParsableArguments {
    @Option(
        help: """
        The device name 
        """
    )
    var deviceName: String?

    @Option(
        help: """
        The runtime name, example "iOS 26.1", "iOS 18.1" for iOS, for macOS is "26.1" or "15.3" 
        """
    )
    var runtimeName: String?
}
