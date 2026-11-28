import Foundation

/// https://stackoverflow.com/questions/25738817/removing-duplicate-elements-from-an-array-in-swift
extension Sequence {
    /// Return the sequence with all duplicates removed.
    ///
    /// Duplicate, in this case, is defined as returning `true` from `comparator`.
    ///
    /// - note: Taken from stackoverflow.com/a/46354989/3141234
    func uniqued(
        _ comparator: @escaping (Element, Element) throws -> Bool
    ) rethrows -> [Element] {
        var buffer: [Element] = []

        for element in self {
            // If element is already in buffer, skip to the next element
            if try buffer.contains(where: { try comparator(element, $0) }) {
                continue
            }

            buffer.append(element)
        }

        return buffer
    }
}
