import Foundation

enum AngleMode: String, CaseIterable, Identifiable {
    case deg = "DEG"
    case rad = "RAD"
    var id: String { rawValue }
}

enum MathError: LocalizedError, Equatable {
    case invalidSyntax(String)
    case divisionByZero
    case domainError(String)

    var errorDescription: String? {
        switch self {
        case .invalidSyntax(let msg): return "Syntax error: \(msg)"
        case .divisionByZero: return "Division by zero"
        case .domainError(let msg): return "Domain error: \(msg)"
        }
    }
}

enum MathEngine {
    static func evaluate(_ expression: String, x: Double? = nil, angleMode: AngleMode = .deg) throws -> Double {
        var parser = Parser(input: expression, xValue: x, angleMode: angleMode)
        let result = try parser.parse()
        guard result.isFinite else { throw MathError.domainError("Result is undefined or infinite") }
        return result
    }

    static func format(_ value: Double) -> String {
        if value.isNaN { return "NaN" }
        if value.isInfinite { return value > 0 ? "∞" : "-∞" }
        if abs(value) < 1e-12 { return "0" }
        if abs(value) >= 1e12 || (abs(value) > 0 && abs(value) < 1e-7) {
            return String(format: "%.6g", value)
        }
        let rounded = (value * 1e10).rounded() / 1e10
        if rounded == rounded.rounded() && abs(rounded) < 1e15 {
            return String(format: "%.0f", rounded)
        }
        var str = String(format: "%.10f", rounded)
        while str.contains(".") && str.hasSuffix("0") { str.removeLast() }
        if str.hasSuffix(".") { str.removeLast() }
        return str
    }

    static func sampleGraph(expression: String, xMin: Double, xMax: Double, steps: Int = 160, angleMode: AngleMode = .rad) -> [(x: Double, y: Double)] {
        guard xMax > xMin, steps > 1 else { return [] }
        let dx = (xMax - xMin) / Double(steps - 1)
        var points: [(Double, Double)] = []
        for i in 0..<steps {
            let xv = xMin + Double(i) * dx
            if let yv = try? evaluate(expression, x: xv, angleMode: angleMode), yv.isFinite, abs(yv) < 1e5 {
                points.append((xv, yv))
            }
        }
        return points
    }

    static func solveLinear(a: Double, b: Double) -> String {
        if abs(a) < 1e-12 {
            return abs(b) < 1e-12 ? "Infinite solutions (0 = 0)" : "No solution"
        }
        return "x = \(format(-b / a))"
    }

    static func solveQuadratic(a: Double, b: Double, c: Double) -> [String] {
        if abs(a) < 1e-12 {
            return [solveLinear(a: b, b: c)]
        }
        let d = b * b - 4 * a * c
        if d > 1e-12 {
            let sd = sqrt(d)
            let x1 = (-b + sd) / (2 * a)
            let x2 = (-b - sd) / (2 * a)
            return ["x₁ = \(format(x1))", "x₂ = \(format(x2))"]
        } else if abs(d) <= 1e-12 {
            return ["x = \(format(-b / (2 * a))) (double root)"]
        } else {
            let real = -b / (2 * a)
            let imag = sqrt(-d) / abs(2 * a)
            return ["x₁ = \(format(real)) + \(format(imag))i", "x₂ = \(format(real)) - \(format(imag))i"]
        }
    }

    /// Numerical real roots of ax³ + bx² + cx + d = 0 using Cardano/trigonometric formula.
    static func solveCubic(a: Double, b: Double, c: Double, d: Double) -> [String] {
        if abs(a) < 1e-12 { return solveQuadratic(a: b, b: c, c: d) }
        let B = b / a, C = c / a, D = d / a
        let p = C - B * B / 3.0
        let q = (2.0 * B * B * B) / 27.0 - (B * C) / 3.0 + D
        let disc = (q * q) / 4.0 + (p * p * p) / 27.0
        let shift = -B / 3.0

        if disc > 1e-12 {
            let sd = sqrt(disc)
            let u = cbrt(-q / 2.0 + sd)
            let v = cbrt(-q / 2.0 - sd)
            let realRoot = u + v + shift
            let re = -(u + v) / 2.0 + shift
            let im = abs((u - v) * sqrt(3.0) / 2.0)
            return [
                "x₁ = \(format(realRoot))",
                "x₂ = \(format(re)) + \(format(im))i",
                "x₃ = \(format(re)) - \(format(im))i"
            ]
        } else if abs(disc) <= 1e-12 {
            let u = cbrt(-q / 2.0)
            return ["x₁ = \(format(2 * u + shift))", "x₂ = x₃ = \(format(-u + shift))"]
        } else {
            let r = sqrt(-pow(p / 3.0, 3))
            let ratio = max(-1.0, min(1.0, -q / (2.0 * r)))
            let phi = acos(ratio)
            let m = 2.0 * sqrt(-p / 3.0)
            let r1 = m * cos(phi / 3.0) + shift
            let r2 = m * cos((phi + 2.0 * .pi) / 3.0) + shift
            let r3 = m * cos((phi + 4.0 * .pi) / 3.0) + shift
            return [r1, r2, r3].sorted().enumerated().map { "x\($0.offset + 1) = \(format($0.element))" }
        }
    }

    static func factorial(_ n: Double) throws -> Double {
        if n < 0 || n.rounded() != n || n > 170 {
            throw MathError.domainError("Factorial requires integer 0...170")
        }
        var acc = 1.0
        let count = Int(n)
        if count <= 1 { return 1.0 }
        for i in 2...count { acc *= Double(i) }
        return acc
    }

    // MARK: - Programmer Bitwise Helpers
    static func formatBases(_ value: Int64) -> (hex: String, dec: String, oct: String, bin: String) {
        let unsigned = UInt64(bitPattern: value)
        return (
            hex: String(unsigned, radix: 16).uppercased(),
            dec: String(value),
            oct: String(unsigned, radix: 8),
            bin: groupedBinary(String(unsigned, radix: 2))
        )
    }

    static func groupedBinary(_ raw: String) -> String {
        let chars = Array(raw.reversed())
        var out: [String] = []
        for idx in stride(from: 0, to: chars.count, by: 4) {
            let chunk = chars[idx..<min(idx + 4, chars.count)].reversed()
            out.append(String(chunk))
        }
        return out.reversed().joined(separator: " ")
    }

    // MARK: - Recursive Descent Parser
    private struct Parser {
        let chars: [Character]
        var pos: Int = 0
        let xValue: Double?
        let angleMode: AngleMode

        init(input: String, xValue: Double?, angleMode: AngleMode) {
            let normalized = input
                .replacingOccurrences(of: "×", with: "*")
                .replacingOccurrences(of: "÷", with: "/")
                .replacingOccurrences(of: "−", with: "-")
                .replacingOccurrences(of: "π", with: "pi")
                .replacingOccurrences(of: "√", with: "sqrt")
                .filter { !$0.isWhitespace }
            self.chars = Array(normalized)
            self.xValue = xValue
            self.angleMode = angleMode
        }

        mutating func parse() throws -> Double {
            if chars.isEmpty { throw MathError.invalidSyntax("Empty expression") }
            let val = try parseExpression()
            if pos < chars.count {
                throw MathError.invalidSyntax("Unexpected '\(chars[pos])'")
            }
            return val
        }

        private mutating func parseExpression() throws -> Double {
            var left = try parseTerm()
            while pos < chars.count {
                let c = chars[pos]
                if c == "+" {
                    pos += 1
                    left += try parseTerm()
                } else if c == "-" {
                    pos += 1
                    left -= try parseTerm()
                } else {
                    break
                }
            }
            return left
        }

        private mutating func parseTerm() throws -> Double {
            var left = try parsePower()
            while pos < chars.count {
                let c = chars[pos]
                if c == "*" {
                    pos += 1
                    left *= try parsePower()
                } else if c == "/" {
                    pos += 1
                    let r = try parsePower()
                    if abs(r) == 0 { throw MathError.divisionByZero }
                    left /= r
                } else if c == "(" || c.isLetter {
                    // Implicit multiplication e.g. 2x, 2(3+4), 3sin(x)
                    left *= try parsePower()
                } else {
                    break
                }
            }
            return left
        }

        private mutating func parsePower() throws -> Double {
            let base = try parseUnary()
            if pos < chars.count && chars[pos] == "^" {
                pos += 1
                let exp = try parsePower()
                let res = pow(base, exp)
                if res.isNaN { throw MathError.domainError("Invalid power") }
                return res
            }
            return base
        }

        private mutating func parseUnary() throws -> Double {
            if pos < chars.count {
                if chars[pos] == "+" {
                    pos += 1
                    return try parseUnary()
                } else if chars[pos] == "-" {
                    pos += 1
                    return -(try parseUnary())
                }
            }
            return try parsePostfix()
        }

        private mutating func parsePostfix() throws -> Double {
            var val = try parsePrimary()
            while pos < chars.count {
                if chars[pos] == "!" {
                    pos += 1
                    val = try MathEngine.factorial(val)
                } else if chars[pos] == "%" {
                    pos += 1
                    val /= 100.0
                } else {
                    break
                }
            }
            return val
        }

        private mutating func parsePrimary() throws -> Double {
            guard pos < chars.count else { throw MathError.invalidSyntax("Unexpected end") }
            let c = chars[pos]
            if c == "(" {
                pos += 1
                let val = try parseExpression()
                guard pos < chars.count && chars[pos] == ")" else {
                    throw MathError.invalidSyntax("Missing ')'")
                }
                pos += 1
                return val
            }
            if c.isNumber || c == "." {
                return try parseNumber()
            }
            if c.isLetter {
                let start = pos
                while pos < chars.count && chars[pos].isLetter { pos += 1 }
                let ident = String(chars[start..<pos]).lowercased()
                if ident == "pi" { return .pi }
                if ident == "e" { return M_E }
                if ident == "x" {
                    guard let xv = xValue else { throw MathError.invalidSyntax("Variable 'x' is unset") }
                    return xv
                }
                let arg: Double
                if pos < chars.count && chars[pos] == "(" {
                    pos += 1
                    arg = try parseExpression()
                    guard pos < chars.count && chars[pos] == ")" else {
                        throw MathError.invalidSyntax("Missing ')' after \(ident)")
                    }
                    pos += 1
                } else {
                    arg = try parseUnary()
                }
                return try applyFunction(ident, arg)
            }
            throw MathError.invalidSyntax("Unexpected character '\(c)'")
        }

        private mutating func parseNumber() throws -> Double {
            let start = pos
            var hasDot = false
            while pos < chars.count {
                let ch = chars[pos]
                if ch.isNumber {
                    pos += 1
                } else if ch == "." && !hasDot {
                    hasDot = true
                    pos += 1
                } else {
                    break
                }
            }
            let numStr = String(chars[start..<pos])
            guard let val = Double(numStr) else {
                throw MathError.invalidSyntax("Invalid number '\(numStr)'")
            }
            return val
        }

        private func toRad(_ v: Double) -> Double { angleMode == .deg ? v * .pi / 180.0 : v }
        private func fromRad(_ v: Double) -> Double { angleMode == .deg ? v * 180.0 / .pi : v }

        private func applyFunction(_ name: String, _ v: Double) throws -> Double {
            switch name {
            case "sin": return sin(toRad(v))
            case "cos": return cos(toRad(v))
            case "tan": return tan(toRad(v))
            case "asin":
                guard abs(v) <= 1 else { throw MathError.domainError("asin domain is [-1, 1]") }
                return fromRad(asin(v))
            case "acos":
                guard abs(v) <= 1 else { throw MathError.domainError("acos domain is [-1, 1]") }
                return fromRad(acos(v))
            case "atan": return fromRad(atan(v))
            case "sqrt":
                guard v >= 0 else { throw MathError.domainError("sqrt of negative number") }
                return sqrt(v)
            case "cbrt": return cbrt(v)
            case "ln":
                guard v > 0 else { throw MathError.domainError("ln requires positive number") }
                return log(v)
            case "log":
                guard v > 0 else { throw MathError.domainError("log requires positive number") }
                return log10(v)
            case "exp": return exp(v)
            case "abs": return abs(v)
            case "floor": return floor(v)
            case "ceil": return ceil(v)
            case "round": return v.rounded()
            default: throw MathError.invalidSyntax("Unknown function '\(name)'")
            }
        }
    }
}
