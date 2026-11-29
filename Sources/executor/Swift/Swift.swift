import ArgumentParser
import Foundation
import SwiftPackage

struct Swift: ParsableCommandEmpty {
    static let configuration = CommandConfiguration(
        commandName: "swift",
        abstract: "Swift command line to extract useful informations.",
        discussion: "",
        subcommands: [
            SwiftBuild.self,
            SwiftTest.self,
            ExportCommand.self
        ]
    )
}
