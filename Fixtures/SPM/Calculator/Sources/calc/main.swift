import Calculator

var calculator = Calculator()
for argument in CommandLine.arguments.dropFirst() {
    guard let operand = Int(argument) else { continue }

    calculator.add(operand)
}

print(calculator.value)
