import ArgumentParser
import DestinationDevices
import Path
import XcodeBuild

struct DocumentationOptions: ParsableArguments {
    @Option(
        help: """
        The location where docc writes the transformed archive.
        If no output-path is provided, docc will perform an in-place transformation of the provided DocC Archive
        """,
        transform: { try AbsolutePath(validating: $0, relativeTo: .currentWorkingDirectory) }
    )
    var outputPath: AbsolutePath?

    @Option(
        help: """
        The base path your documentation website will be hosted at.
        For example, to deploy your site to 'example.com/my_name/my_project/documentation' instead of 'example.com/documentation', pass '/my_name/my_project' as the base path.
        """
    )
    var hostingBasePath: String?

    @Option(
        help: """
        filter schemes
        """
    )
    var filterScheme: [String] = []

    @Option(
        help: """
        Exclude schemes for documentation creation
        """
    )
    var excludeScheme: [String] = []

    @Option(help: "Filter type for documentation archives (default, with-external-libraries)")
    var filterType: FilterDoccArchiveType = .default

    @Flag(help: "Experimental documentation feature")
    var experimentalDocumentation: Bool = false
}
