import CalculatorCore

public struct Calculator {
    public private(set) var value: Int

    public init(value: Int = 0) {
        self.value = value
    }

    public mutating func add(_ operand: Int) {
        value = Arithmetic.add(value, operand)
    }

    public mutating func subtract(_ operand: Int) {
        value = Arithmetic.subtract(value, operand)
    }

    /// Intentionally untested.
    public mutating func reset() {
        value = 0
    }
}
