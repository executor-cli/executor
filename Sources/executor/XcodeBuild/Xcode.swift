import ArgumentParser
import Foundation
import XcodeBuild

/// A struct representing the Xcode command in a command-line tool.
///
/// `Xcode` conforms to `ParsableCommandEmpty`, providing the basic structure for a command-line tool
/// that could perform actions related to Xcode, such as building, running, or managing Xcode projects.
///
/// This struct is empty by design, but it can be extended to include options, flags, and subcommands.
struct Xcode: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "xcodebuild",
        abstract: "Xcode command line to build, test and generate documentation.",
        discussion: "",
        subcommands: [
            Build.self,
            Test.self,
            Scheme.self,
            Destination.self,
            Documentation.self,
            DocumentationMultiPlatform.self,
            Archive.self,
            ExportArchive.self,
            ExportXCTRunner.self
        ]
    )
}
