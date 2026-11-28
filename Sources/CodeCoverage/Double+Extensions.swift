import Foundation

#if os(Linux)
import Glibc
#endif

extension Double {
    func roundToDecimal(_ fractionDigits: Int = 2) -> Double {
        let multiplier = pow(10, Double(fractionDigits))
        return (self * multiplier).roundd() / multiplier
    }

    private func roundd() -> Double {
#if os(Linux)
        return Glibc.round(self)
#endif

        return Foundation.round(self)
    }
}
