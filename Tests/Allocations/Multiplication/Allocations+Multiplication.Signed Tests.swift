#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Multiplication
    import Polarity
    import Testing

    extension Allocations {
        @Test
        func `Multiplication Signed exact by hand`() {
            Self.record(
                "Multiplication.Signed.exact(lhsMagnitude:lhsPolarity:rhsMagnitude:rhsPolarity:)",
                expected: 0
            ) {
                do {
                    Benchmark.consume(
                        try Multiplication.Signed.exact(
                            lhsMagnitude: UInt(3),
                            lhsPolarity: .negative,
                            rhsMagnitude: UInt(7),
                            rhsPolarity: .positive
                        )
                    )
                } catch {}
            }
        }

        @Test
        func `Multiplication Signed saturating by hand`() {
            Self.record(
                "Multiplication.Signed.saturating(lhsMagnitude:lhsPolarity:rhsMagnitude:rhsPolarity:)",
                expected: 0
            ) {
                Benchmark.consume(
                    Multiplication.Signed.saturating(
                        lhsMagnitude: UInt(3),
                        lhsPolarity: .negative,
                        rhsMagnitude: UInt(7),
                        rhsPolarity: .negative
                    )
                )
            }
        }
    }
#endif
