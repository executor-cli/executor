import CalculatorKit
import SwiftUI

@main
struct CalculatorApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct ContentView: View {
    @State private var calculator = Calculator()

    var body: some View {
        VStack(spacing: 16) {
            Text("\(calculator.value)")
                .font(.largeTitle)
            HStack {
                Button("+1") { calculator.add(1) }
                Button("-1") { calculator.subtract(1) }
            }
        }
        .padding()
    }
}
