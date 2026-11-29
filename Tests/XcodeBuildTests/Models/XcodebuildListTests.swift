import Foundation
import Testing
@testable import XcodeBuild

struct XcodebuildListTests {
    @Test(arguments: ["workspace", "project"])
    func decodesWorkspaceAndProjectListings(key: String) throws {
        let json = """
        { "\(key)": { "name": "Calculator", "schemes": ["CalculatorApp", "CalculatorKit"] } }
        """
        let list = try JSONDecoder().decode(XcodebuildList.self, from: Data(json.utf8))
        #expect(list.workspace.name == "Calculator")
        #expect(list.workspace.schemes == ["CalculatorApp", "CalculatorKit"])
    }
}
