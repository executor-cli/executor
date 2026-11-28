import ExecutorCore
import Path

enum BuildInputParserError: FatalError, Equatable {
    case projectNotFound(AbsolutePath)
    case nonSupportedProject(AbsolutePath)
    case projectNotFoundInWorkingDirectory(AbsolutePath)
    case derivedDataNotFound
    case notFoundDocumentationArchivePath(AbsolutePath)
    case notFoundArchivePath(Scheme?)
    case notFoundArchivePaths([Scheme], excludes: [Scheme])
    case notFoundRequiredParameter(String)
    case notFoundDoccArchives
    case notFoundDoccArchivesCurrentDirectory
    case notFoundDoccArchiveCombinedDirectory(String, AbsolutePath)
    case notFoundXCRunPath

    var context: String {
        switch self {
        case .projectNotFound, .nonSupportedProject, .projectNotFoundInWorkingDirectory:
            "We were trying to locate and validate the project at the given path before building it"
        case .notFoundDocumentationArchivePath:
            "We were trying to locate and validate the documentation archive at the given path before building it"
        case .derivedDataNotFound:
            "We were trying to locate the derived data at the given path before building it"
        case .notFoundArchivePath:
            "We were trying to locate the doc archive path before building it"
        case .notFoundArchivePaths:
            "We were trying to locate the doc archive paths before building it"
        case .notFoundRequiredParameter:
            "We were trying to locate a required parameter before building it"
        case .notFoundDoccArchives:
            "We were trying to find docc archives path"
        case .notFoundDoccArchivesCurrentDirectory:
            "We were trying to find the docc archives current directory"
        case .notFoundDoccArchiveCombinedDirectory:
            "We were trying to find the combined docc archives in current directory"
        case .notFoundXCRunPath:
            "We were trying to find the xcrun path"
        }
    }

    var description: String {
        switch self {
        case let .projectNotFound(path):
            "We couldn't find the project at path \(path.pathString)"
        case let .nonSupportedProject(path):
            "The project at path \(path.pathString) is not supported"
        case let .projectNotFoundInWorkingDirectory(path):
            "We couldn't find neither an Xcode workspace or project at path \(path.pathString)"
        case let .notFoundDocumentationArchivePath(path):
            "We couldn't find neither an documentation archive at path \(path.pathString)"
        case .derivedDataNotFound:
            "We couldn't find the derived data at the given path"
        case let .notFoundArchivePath(scheme):
            "We couldn't find the documentation archive for \(scheme.or("not detected")) scheme"
        case let .notFoundRequiredParameter(parameter):
            "We couldn't find the required parameter \(parameter)"
        case .notFoundDoccArchives:
            "We couldn't find the docc archives"
        case let .notFoundArchivePaths(schemes, excludes):
            "We couldn't find the documentation archive for \(schemes.joined(separator: ", ")) schemes, with excluded: \(excludes.joined(separator: ", "))"
        case .notFoundDoccArchivesCurrentDirectory:
            "We couldn't find the current directory where docc archives is located"
        case let .notFoundDoccArchiveCombinedDirectory(combined, path):
            "We couldn't find the combined directory \(combined) at path \(path.pathString)"
        case .notFoundXCRunPath:
            "We couldn't find the xcrun cli path"
        }
    }

    var nextSteps: [String] {
        switch self {
        case let .projectNotFound(path):
            [
                "Ensure the path \(path.pathString) is a valid path and points to an existing project"
            ]
        case let .nonSupportedProject(path):
            [
                "Ensure the path \(path.pathString) is either a .xcworkspace or a .xcodeproj"
            ]
        case let .projectNotFoundInWorkingDirectory(workingDirectory):
            [
                "Ensure an Xcode workspace or project is available in the directory \(workingDirectory.pathString) or pass the path to the workpace or project"
            ]
        case let .notFoundDocumentationArchivePath(workingDirectory):
            [
                "Ensure you are building the documentation archive in the directory \(workingDirectory.pathString)"
            ]
        case .derivedDataNotFound:
            [
                "Ensure that you have specify the derived data path"
            ]
        case let .notFoundArchivePath(scheme):
            [
                "Ensure you have built the documentation archive for scheme for \(scheme.or("not detected")) scheme"
            ]
        case let .notFoundArchivePaths(schemes, excludes):
            [
                "Ensure you have built the documentation archive for \(schemes.joined(separator: ", ")) schemes",
                "Ensure you have a libraries section inside your Swift-Package-Manager Package function",
                "Ensure you are not filtered all you public libraries using excludes: \(excludes.joined(separator: ","))",
                "Ensure you that you are on Swift-Package-Manager context"
            ]
        case let .notFoundRequiredParameter(parameter):
            [
                "Ensure you have specified \(parameter)"
            ]
        case .notFoundDoccArchives:
            [
                "Ensure that you use the right DerivedData",
                "Ensure that you selected the right packages inside --filterScheme",
                "Ensure that you use the right package name for SPM project"
            ]
        case .notFoundDoccArchivesCurrentDirectory:
            [
                "Ensure that the docc archive have a parent directory"
            ]
        case let .notFoundDoccArchiveCombinedDirectory(combined, path):
            [
                "Ensure that the combined \(combined) file is generated",
                "Ensure that the parent folder exist at \(path.pathString)"
            ]
        case .notFoundXCRunPath:
            [
                "Ensure that xcode is installed",
                "Ensure that we are running on macOS"
            ]
        }
    }
}
