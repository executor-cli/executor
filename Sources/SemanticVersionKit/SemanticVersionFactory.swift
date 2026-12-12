import ExecutorCore
import Foundation

/// Factory for semantic version utility instances.
public enum SemanticVersionFactory {
    /// Creates the default semantic version validation use case.
    public static func makeValidationUseCase(log: ServiceLog = ServiceLog())
        -> any SemanticVersionValidationUseCase {
        SemanticVersionValidationUseCaseDefault(log: log)
    }
}
