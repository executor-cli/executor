import Foundation

/// Factory for semantic version utility instances.
public enum SemanticVersionFactory {
    /// Creates the default semantic version validation use case.
    public static func makeValidationUseCase() -> any SemanticVersionValidationUseCase {
        SemanticVersionValidationUseCaseDefault()
    }
}
