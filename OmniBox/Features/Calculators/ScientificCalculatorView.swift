import SwiftUI

struct ScientificCalculatorView: View {
    @State private var expression = ""
    @State private var resultText = "0"
    @State private var angleMode: AngleMode = .deg
    @State private var memory: Double = 0
    @State private var history: [(expr: String, res: String)] = []
    @State private var errorText: String?

    private let sciRows: [[String]] = [
        ["sin(", "cos(", "tan(", "sqrt(", "π"],
        ["ln(", "log(", "(", ")", "^"],
        ["MC", "MR", "M+", "!", "%"]
    ]

    private let numRows: [[String]] = [
        ["C", "⌫", "÷", "×"],
        ["7", "8", "9", "−"],
        ["4", "5", "6", "+"],
        ["1", "2", "3", "="],
        ["0", ".", "e", "ANS"]
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                VStack(alignment: .trailing, spacing: 6) {
                    HStack {
                        Picker("Angle", selection: $angleMode) {
                            ForEach(AngleMode.allCases) { m in Text(m.rawValue).tag(m) }
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 120)
                        Spacer()
                        if memory != 0 {
                            Text("M: \(MathEngine.format(memory))")
                                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                    Text(expression.isEmpty ? " " : expression)
                        .font(.title3.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Text(errorText ?? resultText)
                        .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(errorText != nil ? Color.red : Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityIdentifier("calc_result")
                }
                .omniCard(padding: 16)

                ForEach(sciRows, id: \.self) { row in
                    HStack(spacing: 8) {
                        ForEach(row, id: \.self) { key in
                            Button { tapKey(key) } label: {
                                Text(key)
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 38)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }

                ForEach(numRows, id: \.self) { row in
                    HStack(spacing: 10) {
                        ForEach(row, id: \.self) { key in
                            Button { tapKey(key) } label: {
                                Text(key)
                                    .font(.title3.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 54)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(buttonColor(key))
                            .accessibilityIdentifier("calc_key_\(key)")
                        }
                    }
                }

                if !history.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("History").font(.headline)
                            Spacer()
                            Button("Clear") { history.removeAll() }.font(.caption)
                        }
                        ForEach(Array(history.prefix(12).enumerated()), id: \.offset) { _, item in
                            Button {
                                expression = item.expr
                                resultText = item.res
                            } label: {
                                HStack {
                                    Text(item.expr).font(.caption).foregroundStyle(.secondary)
                                    Spacer()
                                    Text("= \(item.res)").font(.subheadline.weight(.semibold).monospacedDigit())
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func buttonColor(_ key: String) -> Color {
        switch key {
        case "=": return .indigo
        case "C", "⌫": return .red.opacity(0.85)
        case "÷", "×", "−", "+": return .orange
        default: return Color(uiColor: .secondarySystemFill).opacity(0.95)
        }
    }

    private func tapKey(_ key: String) {
        Haptics.tap(.light)
        errorText = nil
        switch key {
        case "C":
            expression = ""
            resultText = "0"
        case "⌫":
            if !expression.isEmpty { expression.removeLast() }
        case "=":
            guard !expression.isEmpty else { return }
            do {
                let v = try MathEngine.evaluate(expression, angleMode: angleMode)
                let formatted = MathEngine.format(v)
                history.insert((expression, formatted), at: 0)
                resultText = formatted
                expression = formatted
                Haptics.success()
            } catch {
                errorText = error.localizedDescription
                Haptics.error()
            }
        case "MC": memory = 0
        case "MR": expression += MathEngine.format(memory)
        case "M+":
            if let v = try? MathEngine.evaluate(expression.isEmpty ? resultText : expression, angleMode: angleMode) {
                memory += v
            }
        case "ANS":
            expression += resultText
        default:
            expression += key
        }
    }
}
