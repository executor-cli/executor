public enum Arithmetic {
    public static func add(_ lhs: Int, _ rhs: Int) -> Int {
        lhs + rhs
    }

    public static func subtract(_ lhs: Int, _ rhs: Int) -> Int {
        lhs - rhs
    }

    /// Intentionally untested: keeps coverage below 100% at a known value.
    public static func multiply(_ lhs: Int, _ rhs: Int) -> Int {
        lhs * rhs
    }
}

#if FIXTURE_WARNING
#warning("fixture warning")
#endif

#if FIXTURE_BUILD_ERROR
let fixtureBuildError: Int = "not an int"
#endif
