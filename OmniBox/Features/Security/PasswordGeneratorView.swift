import SwiftUI

struct PasswordGeneratorView: View {
    @State private var mode = 0 // 0 = password, 1 = passphrase
    @State private var length: Double = 20
    @State private var upper = true
    @State private var lower = true
    @State private var digits = true
    @State private var symbols = true
    @State private var avoidAmbiguous = true

    @State private var wordCount = 4
    @State private var separator = "-"
    @State private var capitalize = true

    @State private var generated = ""

    private var entropy: Double { CryptoEngine.passwordEntropyBits(generated) }
    private var strength: String { CryptoEngine.passwordStrengthLabel(bits: entropy) }
    private var strengthColor: Color {
        switch entropy {
        case ..<45: return .red
        case 45..<65: return .orange
        case 65..<90: return .blue
        default: return .green
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Mode", selection: $mode) {
                    Text("Password").tag(0)
                    Text("Passphrase").tag(1)
                }
                .pickerStyle(.segmented)
                .onChange(of: mode) { _, _ in regenerate() }

                VStack(spacing: 12) {
                    Text(generated)
                        .font(.system(.title3, design: .monospaced).weight(.semibold))
                        .textSelection(.enabled)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: 56)

                    ProgressView(value: min(1.0, entropy / 128.0))
                        .tint(strengthColor)
                    HStack {
                        Text(strength).font(.caption.bold()).foregroundStyle(strengthColor)
                        Spacer()
                        Text(String(format: "%.0f bits entropy", entropy)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                    }
                    HStack(spacing: 12) {
                        Button(action: regenerate) {
                            Label("Regenerate", systemImage: "arrow.clockwise")
                        }.buttonStyle(.borderedProminent)
                        CopyButton(text: generated, label: "Copy").buttonStyle(.bordered)
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    if mode == 0 {
                        HStack { Text("Length"); Spacer(); Text("\(Int(length))").bold() }
                        Slider(value: $length, in: 8...64, step: 1).onChange(of: length) { _, _ in regenerate() }
                        Toggle("Uppercase (A–Z)", isOn: $upper)
                        Toggle("Lowercase (a–z)", isOn: $lower)
                        Toggle("Digits (0–9)", isOn: $digits)
                        Toggle("Symbols (!@#$…)", isOn: $symbols)
                        Toggle("Avoid ambiguous (0/O, l/1/I)", isOn: $avoidAmbiguous)
                    } else {
                        Stepper("Words: \(wordCount)", value: $wordCount, in: 3...8)
                        Picker("Separator", selection: $separator) {
                            Text("Dash (-)").tag("-")
                            Text("Dot (.)").tag(".")
                            Text("Underscore (_)").tag("_")
                            Text("Space").tag(" ")
                        }
                        Toggle("Capitalize Words", isOn: $capitalize)
                    }
                }
                .onChange(of: upper) { _, _ in regenerate() }
                .onChange(of: lower) { _, _ in regenerate() }
                .onChange(of: digits) { _, _ in regenerate() }
                .onChange(of: symbols) { _, _ in regenerate() }
                .onChange(of: avoidAmbiguous) { _, _ in regenerate() }
                .onChange(of: wordCount) { _, _ in regenerate() }
                .onChange(of: separator) { _, _ in regenerate() }
                .onChange(of: capitalize) { _, _ in regenerate() }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
        .onAppear { if generated.isEmpty { regenerate() } }
    }

    private func regenerate() {
        if mode == 0 {
            generated = CryptoEngine.generatePassword(.init(
                length: Int(length), includeUpper: upper, includeLower: lower,
                includeDigits: digits, includeSymbols: symbols, avoidAmbiguous: avoidAmbiguous
            ))
        } else {
            generated = CryptoEngine.generatePassphrase(wordCount: wordCount, separator: separator, capitalize: capitalize)
        }
        Haptics.tap(.light)
    }
}
