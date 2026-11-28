import Foundation
import Path

public enum FilterDoccArchiveType: String, Codable, CaseIterable, Sendable {
    case `default`
    case withExternalLibraries = "with-external-libraries"
}

/// Filters a list of `.doccarchive` paths to the subset that should be published.
public protocol FilterDoccArchivesUseCase {
    /// Returns the archives that match the given product list, excluding any schemes in `excludeSchemes`.
    /// - Parameters:
    ///   - archives: All discovered `.doccarchive` paths.
    ///   - products: Product names to include.
    ///   - excludeSchemes: Scheme names to exclude from the result.
    func filter(
        archives: [AbsolutePath],
        products: [String],
        excludingSchemes excludeSchemes: [String]
    ) -> [AbsolutePath]
}

extension FilterDoccArchivesUseCase where Self == FilterDoccArchivesUseCaseDefault {
    static var `default`: FilterDoccArchivesUseCase {
        FilterDoccArchivesUseCaseDefault()
    }
}

struct FilterDoccArchivesUseCaseDefault: FilterDoccArchivesUseCase {
    func filter(
        archives: [AbsolutePath],
        products: [String],
        excludingSchemes excludeSchemes: [String]
    ) -> [AbsolutePath] {
        // First, remove excluded schemes from the product list
        let allowedProducts = products.filter { !excludeSchemes.contains($0) }

        // Then, deduplicate archives and keep only those matching allowed products
        let unique = archives.uniqued {
            $0.basenameWithoutExt == $1.basenameWithoutExt
        }
        return unique.filter { allowedProducts.contains($0.basenameWithoutExt) }
    }
}

extension FilterDoccArchivesUseCase where Self == FilterDoccArchivesUseCaseDefault {
    static var withExternalLibraries: FilterDoccArchivesUseCase {
        FilterDoccArchivesUseCaseIntegrateExternalLibrary()
    }
}

struct FilterDoccArchivesUseCaseIntegrateExternalLibrary: FilterDoccArchivesUseCase {
    func filter(
        archives: [AbsolutePath],
        products: [String],
        excludingSchemes excludeSchemes: [String]
    ) -> [AbsolutePath] {
        let unique = archives.uniqued {
            $0.basenameWithoutExt == $1.basenameWithoutExt
        }
        return unique.filter { !excludeSchemes.contains($0.basenameWithoutExt) }
    }
}
