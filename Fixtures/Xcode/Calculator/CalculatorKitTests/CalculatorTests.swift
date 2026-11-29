import CalculatorKit
import Testing

struct CalculatorTests {
    @Test
    func addThenSubtract() {
        var calculator = Calculator(value: 10)
        calculator.add(5)
        calculator.subtract(3)
        #expect(calculator.value == 12)
    }

#if FIXTURE_FAIL
    @Test
    func fixtureFailure() {
        #expect(Calculator(value: 1).value == 2, "fixture failure")
    }
#endif
}
