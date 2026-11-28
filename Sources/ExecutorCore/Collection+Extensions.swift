import Foundation

extension Collection {
    /// Safely accesses an element in the collection using an index.
    ///
    /// - Parameter index: The index of the element to access.
    /// - Returns: The element at the specified index if it exists, or `nil` otherwise.
    ///
    /// This subscript provides a safe way to access an element in the collection using an index. It checks
    /// whether the collection contains the specified index before accessing the element. If the index is
    /// valid, it returns the element at that index; otherwise, it returns `nil`.
    package subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

extension Sequence where Element: Hashable {
    package func uniqued() -> [Element] {
        var set = Set<Element>()
        return filter { set.insert($0).inserted }
    }
}
