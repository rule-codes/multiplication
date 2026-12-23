import Multiplication
import Polarity
import Testing

enum `Multiplication Tests` {}

extension `Multiplication Tests` {
    @Suite
    struct `Multiplication kernels implement checked exact and saturating arithmetic` {

        @Test
        func `Reporting returns the wrapping product and flags overflow exactly when the product is out of range`() {
            forEveryPair(of: UInt8.self) { lhs, rhs, oracle in
                let reported = Multiplication.reporting(lhs, rhs)
                #expect(reported.value == lhs &* rhs)
                #expect(reported.overflow == !fits(oracle, in: UInt8.self))
            }
            forEveryPair(of: Int8.self) { lhs, rhs, oracle in
                let reported = Multiplication.reporting(lhs, rhs)
                #expect(reported.value == lhs &* rhs)
                #expect(reported.overflow == !fits(oracle, in: Int8.self))
            }
        }

        @Test
        func `Exact throws exactly when reporting flags overflow and otherwise returns the true product`() {
            forEveryPair(of: UInt8.self) { lhs, rhs, oracle in
                do throws(Multiplication.Error) {
                    let exact = try Multiplication.exact(lhs, rhs)
                    #expect(!Multiplication.reporting(lhs, rhs).overflow)
                    #expect(Int(exact) == oracle)
                } catch {
                    #expect(Multiplication.reporting(lhs, rhs).overflow)
                    #expect(error == .overflow)
                }
            }
            forEveryPair(of: Int8.self) { lhs, rhs, oracle in
                do throws(Multiplication.Error) {
                    let exact = try Multiplication.exact(lhs, rhs)
                    #expect(!Multiplication.reporting(lhs, rhs).overflow)
                    #expect(Int(exact) == oracle)
                } catch {
                    #expect(Multiplication.reporting(lhs, rhs).overflow)
                    #expect(error == .overflow)
                }
            }
        }

        @Test
        func `Saturating returns the true product, or on overflow the extreme with the sign of the true product`() {
            forEveryPair(of: UInt8.self) { lhs, rhs, oracle in
                #expect(Multiplication.saturating(lhs, rhs) == (fits(oracle, in: UInt8.self) ? UInt8(oracle) : .max))
            }
            forEveryPair(of: Int8.self) { lhs, rhs, oracle in
                let expected: Int8 = fits(oracle, in: Int8.self) ? Int8(oracle) : (oracle < 0 ? .min : .max)
                #expect(Multiplication.saturating(lhs, rhs) == expected)
            }
        }

        @Test
        func `Saturating by a power of two returns the true product, or on overflow the extreme with the sign of the value`() {
            for exponent in UInt(0)...20 {
                for value in UInt8.min...UInt8.max {
                    let oracle = Int(value) << exponent
                    let expected: UInt8 = fits(oracle, in: UInt8.self) ? UInt8(oracle) : .max
                    #expect(Multiplication.saturating(value, powerOfTwo: exponent) == expected)
                }
                for value in Int8.min...Int8.max {
                    let oracle = Int(value) << exponent
                    let expected: Int8 = fits(oracle, in: Int8.self) ? Int8(oracle) : (oracle < 0 ? .min : .max)
                    #expect(Multiplication.saturating(value, powerOfTwo: exponent) == expected)
                }
            }
        }

        @Test
        func `Saturating by a power of two past every width keeps zero and saturates the rest`() {
            #expect(Multiplication.saturating(0, powerOfTwo: .max) == 0)
            #expect(Multiplication.saturating(1, powerOfTwo: .max) == Int.max)
            #expect(Multiplication.saturating(-1, powerOfTwo: .max) == Int.min)
            #expect(Multiplication.saturating(UInt64(1), powerOfTwo: 63) == 1 << 63)
            #expect(Multiplication.saturating(UInt64(1), powerOfTwo: 64) == .max)
        }

        @Test
        func `signed saturation chooses the product-sign extreme`() {
            #expect(Multiplication.saturating(Int8.max, 2) == Int8.max)
            #expect(Multiplication.saturating(Int8.min, 2) == Int8.min)
            #expect(Multiplication.saturating(Int8.min, -2) == Int8.max)
            #expect(Multiplication.saturating(Int8.max, -2) == Int8.min)
            #expect(Multiplication.saturating(UInt8.max, 2) == UInt8.max)
        }

        @Test
        func `signed magnitude normal multiplication normalizes zero and preserves full width`() throws {
            let zero = try Multiplication.Signed.exact(
                lhsMagnitude: UInt.zero,
                lhsPolarity: .negative,
                rhsMagnitude: UInt.max,
                rhsPolarity: .positive
            )
            let negativeMaximum = try Multiplication.Signed.exact(
                lhsMagnitude: UInt.max,
                lhsPolarity: .negative,
                rhsMagnitude: 1,
                rhsPolarity: .positive
            )
            #expect(zero.polarity == .positive)
            #expect(zero.magnitude == 0)
            #expect(negativeMaximum.polarity == .negative)
            #expect(negativeMaximum.magnitude == .max)
            #expect(throws: Multiplication.Error.overflow) {
                try Multiplication.Signed.exact(
                    lhsMagnitude: UInt.max,
                    lhsPolarity: .negative,
                    rhsMagnitude: 2,
                    rhsPolarity: .negative
                )
            }

            let saturated = Multiplication.Signed.saturating(
                lhsMagnitude: UInt.max,
                lhsPolarity: .negative,
                rhsMagnitude: 2,
                rhsPolarity: .positive
            )
            #expect(saturated.polarity == .negative)
            #expect(saturated.magnitude == .max)
        }

        @Test
        func `A signed product is positive for equal polarities and negative for different ones, and overflow is judged on the magnitude alone`() {
            for lhsPolarity in Polarity.allCases {
                for rhsPolarity in Polarity.allCases {
                    let polarity: Polarity = lhsPolarity == rhsPolarity ? .positive : .negative
                    for lhs in UInt8(1)...UInt8.max {
                        for rhs in UInt8(1)...UInt8.max {
                            let oracle = UInt16(lhs) * UInt16(rhs)
                            let overflows = oracle > UInt16(UInt8.max)
                            let saturated = Multiplication.Signed.saturating(
                                lhsMagnitude: lhs,
                                lhsPolarity: lhsPolarity,
                                rhsMagnitude: rhs,
                                rhsPolarity: rhsPolarity
                            )
                            #expect(saturated.polarity == polarity)
                            #expect(saturated.magnitude == (overflows ? UInt8.max : UInt8(oracle)))
                            do throws(Multiplication.Error) {
                                let exact = try Multiplication.Signed.exact(
                                    lhsMagnitude: lhs,
                                    lhsPolarity: lhsPolarity,
                                    rhsMagnitude: rhs,
                                    rhsPolarity: rhsPolarity
                                )
                                #expect(!overflows)
                                #expect(exact.polarity == polarity)
                                #expect(exact.magnitude == UInt8(truncatingIfNeeded: oracle))
                            } catch {
                                #expect(overflows)
                            }
                        }
                    }
                }
            }
        }

        @Test
        func `A signed product never returns negative zero`() throws {
            for lhsPolarity in Polarity.allCases {
                for rhsPolarity in Polarity.allCases {
                    for magnitude in UInt8.min...UInt8.max {
                        let exact = try Multiplication.Signed.exact(
                            lhsMagnitude: UInt8.zero,
                            lhsPolarity: lhsPolarity,
                            rhsMagnitude: magnitude,
                            rhsPolarity: rhsPolarity
                        )
                        let saturated = Multiplication.Signed.saturating(
                            lhsMagnitude: magnitude,
                            lhsPolarity: lhsPolarity,
                            rhsMagnitude: UInt8.zero,
                            rhsPolarity: rhsPolarity
                        )
                        #expect(exact.polarity == .positive && exact.magnitude == 0)
                        #expect(saturated.polarity == .positive && saturated.magnitude == 0)
                    }
                }
            }
        }
    }
}

private func fits<Value: FixedWidthInteger>(_ oracle: Int, in _: Value.Type) -> Bool {
    (Int(Value.min)...Int(Value.max)).contains(oracle)
}

private func forEveryPair<Value: FixedWidthInteger>(
    of _: Value.Type,
    _ body: (Value, Value, Int) -> Void
) {
    for lhs in Value.min...Value.max {
        for rhs in Value.min...Value.max {
            body(lhs, rhs, Int(lhs) * Int(rhs))
        }
    }
}
