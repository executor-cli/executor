import Foundation

// MARK: - Welcome

struct SwiftCoverageReport: Codable, Sendable {
    // MARK: Datum

    struct Datum: Codable, Sendable {
        let files: [File]
        let functions: [Function]
        let totals: Totals

        // MARK: File

        struct File: Codable, Sendable {
            let filename: String
            let segments: [Segment]
            let summary: Totals

            enum CodingKeys: String, CodingKey {
                case filename
                case segments
                case summary
            }

            // MARK: Segment

            struct Segment: Codable {
                let line: Int // The line where this segment begins
                let column: Int // The column where this segment begins
                let count: UInt64 // The execution count, or zero if no count was recorded.
                let hasCount: Bool // When false, the segment was uninstrumented or skipped.
                let isRegionEntry: Bool // Whether this enters a new region or returns to a previous count.

                init(from decoder: Decoder) throws {
                    var container = try decoder.unkeyedContainer()
                    self.line = try container.decode(Int.self)
                    self.column = try container.decode(Int.self)
                    self.count = try container.decode(UInt64.self)
                    self.hasCount = try container.decode(Bool.self)
                    self.isRegionEntry = try container.decode(Bool.self)
                }

                func encode(to encoder: Encoder) throws {
                    var container = encoder.unkeyedContainer()
                    try container.encode(line)
                    try container.encode(column)
                    try container.encode(count)
                    try container.encode(hasCount)
                    try container.encode(isRegionEntry)
                }
            }
        }

        // MARK: Totals

        struct Totals: Codable, Sendable {
            let branches: Branches
            let functions: Branches
            let instantiations: Branches
            let lines: Branches
            let regions: Branches
        }

        // MARK: Function

        struct Function: Codable, Sendable {
            let branches: [Branches]
            let count: Int
            let filenames: [String]
            let name: String
            let regions: [[Int]]

            enum CodingKeys: String, CodingKey {
                case branches
                case count
                case filenames
                case name
                case regions
            }
        }

        // MARK: Branches

        struct Branches: Codable, Sendable {
            let count, covered: Int
            let notcovered: Int?
            let percent: Double
        }
    }

    let data: [Datum]
    let type: String
    let version: String
}
