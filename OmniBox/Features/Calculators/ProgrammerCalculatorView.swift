import SwiftUI

struct ProgrammerCalculatorView: View {
    enum Base: String, CaseIterable, Identifiable {
        case hex = "HEX", dec = "DEC", oct = "OCT", bin = "BIN"
        var id: String { rawValue }
        var radix: Int {
            switch self {
            case .hex: return 16
            case .dec: return 10
            case .oct: return 8
            case .bin: return 2
            }
        }
    }

    @State private var base: Base = .dec
    @State private var inputA = "255"
    @State private var inputB = "15"

    private var valA: Int64 { Int64(inputA.filter { !$0.isWhitespace }, radix: base.radix) ?? 0 }
    private var valB: Int64 { Int64(inputB.filter { !$0.isWhitespace }, radix: base.radix) ?? 0 }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("Input Base", selection: $base) {
                        ForEach(Base.allCases) { b in Text(b.rawValue).tag(b) }
                    }
                    .pickerStyle(.segmented)
                    TextField("Value A (\(base.rawValue))", text: $inputA)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                        .font(.body.monospaced())
                    let fmt = MathEngine.formatBases(valA)
                    baseRow("HEX", fmt.hex)
                    baseRow("DEC", fmt.dec)
                    baseRow("OCT", fmt.oct)
                    baseRow("BIN", fmt.bin)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Bitwise Operations (A op B)").font(.headline)
                    TextField("Value B (\(base.rawValue))", text: $inputB)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.characters)
                        .font(.body.monospaced())
                    bitRow("A AND B", valA & valB)
                    bitRow("A OR B", valA | valB)
                    bitRow("A XOR B", valA ^ valB)
                    bitRow("NOT A (32-bit)", Int64(UInt32(truncatingIfNeeded: ~valA)))
                    bitRow("A << 1", valA &<< 1)
                    bitRow("A >> 1", valA >> 1)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func baseRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption.weight(.bold)).foregroundStyle(.secondary).frame(width: 40, alignment: .leading)
            Text(value).font(.subheadline.monospaced()).textSelection(.enabled)
            Spacer()
            CopyButton(text: value, label: "").labelStyle(.iconOnly)
        }
    }

    private func bitRow(_ label: String, _ value: Int64) -> some View {
        let f = MathEngine.formatBases(value)
        return VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Text("DEC \(f.dec) • 0x\(f.hex)").font(.caption.monospacedDigit())
            }
            Text(f.bin).font(.caption2.monospaced()).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}
