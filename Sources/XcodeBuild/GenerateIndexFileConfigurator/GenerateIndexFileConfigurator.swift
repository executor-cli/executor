import ExecutorCore
import Foundation
import Path
import Stencil

/// Factory that creates the appropriate `GenerateIndexFileConfigurator` for a given output strategy.
public enum GenerateIndexFileConfiguratorFactory {
    /// Available index-file generation strategies.
    public enum GenerateIndexFileConfiguratorType {
        /// Single-target plain HTML index.
        case `default`
        /// Stencil-template-based index.
        case stencil
        /// Multi-platform merge index.
        case mergeMultiPlatform
        /// Basic merge index.
        case merge
    }

    /// Creates a configurator for the given strategy.
    /// - Parameter type: The index generation strategy to use.
    public static func make(
        using type: GenerateIndexFileConfiguratorType
    ) -> GenerateIndexFileConfigurator {
        switch type {
        case .default:
            GenerateIndexFileConfiguratorDefault()
        case .stencil:
            GenerateIndexFileConfiguratorStencil(printer: PrinterFactory.create())
        case .mergeMultiPlatform:
            GenerateIndexFileConfiguratorMultiPlatform(printer: PrinterFactory.create())
        case .merge:
            GenerateIndexFileConfiguratorMerge()
        }
    }
}

/// Generates the root `index.html` that links to one or more DocC archives.
public protocol GenerateIndexFileConfigurator {
    /// The accumulated HTML content of the index file.
    var indexFileContent: String { get }

    /// Appends an entry for a single `.doccarchive` to the index.
    /// - Parameters:
    ///   - doccarchive: Path to the `.doccarchive` to include.
    ///   - hostingBasePath: Optional hosting base path prefix for hosted deployments.
    func generateIndexForDocumentation(
        doccarchive: AbsolutePath,
        hostingBasePath: String?
    ) -> Self

    /// Appends entries for multiple `.doccarchive` files to the index.
    /// - Parameters:
    ///   - doccArchives: Paths to the `.doccarchive` files to include.
    ///   - hostingBasePath: Optional hosting base path prefix for hosted deployments.
    func generateIndexForDocumentations(
        doccArchives: [AbsolutePath],
        hostingBasePath: String?
    ) -> Self
}
