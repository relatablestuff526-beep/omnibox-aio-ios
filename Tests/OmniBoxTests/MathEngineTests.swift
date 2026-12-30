import XCTest
@testable import OmniBox

final class MathEngineTests: XCTestCase {
    func testOrderOfOperationsAndImplicitMultiply() throws {
        XCTAssertEqual(try MathEngine.evaluate("2 + 3 * 4"), 14, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("(2 + 3) * 4"), 20, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("2^3^2"), 512, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("2(3 + 4)"), 14, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("2x + 3", x: 5), 13, accuracy: 1e-9)
    }

    func testTrigAndFunctions() throws {
        XCTAssertEqual(try MathEngine.evaluate("sin(30)", angleMode: .deg), 0.5, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("cos(pi)", angleMode: .rad), -1.0, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("sqrt(144) + 5!"), 132, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("log(1000) + ln(e)"), 4, accuracy: 1e-9)
        XCTAssertEqual(try MathEngine.evaluate("50% * 200"), 100, accuracy: 1e-9)
    }

    func testErrors() {
        XCTAssertThrowsError(try MathEngine.evaluate("10 / 0"))
        XCTAssertThrowsError(try MathEngine.evaluate("sqrt(-1)"))
        XCTAssertThrowsError(try MathEngine.evaluate("(2 + 3"))
        XCTAssertThrowsError(try MathEngine.evaluate("foo(2)"))
    }

    func testGraphSamplerAndPolynomialSolvers() {
        let pts = MathEngine.sampleGraph(expression: "x^2", xMin: -2, xMax: 2, steps: 5)
        XCTAssertEqual(pts.count, 5)
        XCTAssertEqual(pts[0].y, 4, accuracy: 1e-9)
        XCTAssertEqual(pts[2].y, 0, accuracy: 1e-9)

        XCTAssertEqual(MathEngine.solveLinear(a: 2, b: -8), "x = 4")
        let qReal = MathEngine.solveQuadratic(a: 1, b: -3, c: 2)
        XCTAssertEqual(qReal, ["x₁ = 2", "x₂ = 1"])
        let qComplex = MathEngine.solveQuadratic(a: 1, b: 0, c: 1)
        XCTAssertTrue(qComplex[0].contains("i"))

        let cubic = MathEngine.solveCubic(a: 1, b: -6, c: 11, d: -6)
        XCTAssertEqual(cubic, ["x1 = 1", "x2 = 2", "x3 = 3"])
    }

    func testProgrammerBases() {
        let fmt = MathEngine.formatBases(255)
        XCTAssertEqual(fmt.hex, "FF")
        XCTAssertEqual(fmt.dec, "255")
        XCTAssertEqual(fmt.oct, "377")
        XCTAssertEqual(fmt.bin, "1111 1111")
    }
}
