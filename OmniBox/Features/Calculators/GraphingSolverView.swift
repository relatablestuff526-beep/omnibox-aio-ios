import Charts
import SwiftUI

struct GraphingSolverView: View {
    @State private var functionText = "x^2 - 4"
    @State private var xMin = "-6"
    @State private var xMax = "6"
    @State private var angleMode: AngleMode = .rad

    @State private var degree = 2
    @State private var coefA = "1"
    @State private var coefB = "-3"
    @State private var coefC = "2"
    @State private var coefD = "0"

    private var points: [(x: Double, y: Double)] {
        let lo = Double(xMin) ?? -6
        let hi = Double(xMax) ?? 6
        return MathEngine.sampleGraph(expression: functionText, xMin: lo, xMax: hi, steps: 140, angleMode: angleMode)
    }

    private var roots: [String] {
        let a = Double(coefA) ?? 0
        let b = Double(coefB) ?? 0
        let c = Double(coefC) ?? 0
        let d = Double(coefD) ?? 0
        switch degree {
        case 1: return [MathEngine.solveLinear(a: a, b: b)]
        case 2: return MathEngine.solveQuadratic(a: a, b: b, c: c)
        default: return MathEngine.solveCubic(a: a, b: b, c: c, d: d)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Function Plotter  y = f(x)").font(.headline)
                    HStack {
                        TextField("e.g. sin(x) or x^2 - 4", text: $functionText)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        Picker("", selection: $angleMode) {
                            ForEach(AngleMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        .frame(width: 80)
                    }
                    HStack {
                        TextField("x min", text: $xMin).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                        TextField("x max", text: $xMax).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                    }
                    if points.isEmpty {
                        Text("Enter a valid expression in x.").font(.caption).foregroundStyle(.red)
                    } else {
                        Chart(Array(points.enumerated()), id: \.offset) { _, pt in
                            LineMark(x: .value("x", pt.x), y: .value("y", pt.y))
                                .foregroundStyle(Color.accentColor)
                        }
                        .frame(height: 210)
                    }
                    HStack {
                        ForEach(["sin(x)", "cos(x)", "x^2-4", "x^3-3x"], id: \.self) { preset in
                            Button(preset) { functionText = preset }
                                .font(.caption2).buttonStyle(.bordered)
                        }
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Polynomial Equation Solver").font(.headline)
                    Picker("Degree", selection: $degree) {
                        Text("Linear").tag(1)
                        Text("Quadratic").tag(2)
                        Text("Cubic").tag(3)
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        TextField("a", text: $coefA).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                        TextField("b", text: $coefB).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                        if degree >= 2 {
                            TextField("c", text: $coefC).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                        }
                        if degree >= 3 {
                            TextField("d", text: $coefD).textFieldStyle(.roundedBorder).keyboardType(.numbersAndPunctuation)
                        }
                    }
                    Text(degree == 1 ? "ax + b = 0" : (degree == 2 ? "ax² + bx + c = 0" : "ax³ + bx² + cx + d = 0"))
                        .font(.caption).foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(roots, id: \.self) { r in
                            Text(r).font(.headline.monospacedDigit()).foregroundStyle(Color.accentColor)
                        }
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
