import SwiftUI

struct ColorStudioView: View {
    @EnvironmentObject private var store: VaultAndSecurityStore
    @State private var foreground: Color = .indigo
    @State private var background: Color = .white
    @State private var paletteName = "My Palette"

    private var fgRGB: (r: Double, g: Double, b: Double) { extractRGB(foreground) }
    private var bgRGB: (r: Double, g: Double, b: Double) { extractRGB(background) }
    private var hexFG: String {
        String(format: "#%02X%02X%02X", Int(fgRGB.r * 255), Int(fgRGB.g * 255), Int(fgRGB.b * 255))
    }
    private var hslText: String {
        let r = fgRGB.r, g = fgRGB.g, b = fgRGB.b
        let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
        let l = (mx + mn) / 2
        let s = d == 0 ? 0 : d / (1 - abs(2 * l - 1))
        var h = 0.0
        if d != 0 {
            if mx == r { h = ((g - b) / d).truncatingRemainder(dividingBy: 6) }
            else if mx == g { h = (b - r) / d + 2 }
            else { h = (r - g) / d + 4 }
            h *= 60; if h < 0 { h += 360 }
        }
        return String(format: "hsl(%.0f°, %.0f%%, %.0f%%)", h, s * 100, l * 100)
    }
    private var cmykText: String {
        let k = 1 - max(fgRGB.r, fgRGB.g, fgRGB.b)
        if k >= 0.999 { return "cmyk(0%, 0%, 0%, 100%)" }
        let c = (1 - fgRGB.r - k) / (1 - k)
        let m = (1 - fgRGB.g - k) / (1 - k)
        let y = (1 - fgRGB.b - k) / (1 - k)
        return String(format: "cmyk(%.0f%%, %.0f%%, %.0f%%, %.0f%%)", c * 100, m * 100, y * 100, k * 100)
    }
    private var contrastRatio: Double {
        let l1 = relativeLuminance(fgRGB)
        let l2 = relativeLuminance(bgRGB)
        return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 16).fill(background)
                        .frame(height: 110)
                        .overlay(
                            VStack {
                                Text("Sample Aa Bb 123").font(.title2.bold()).foregroundStyle(foreground)
                                Text(String(format: "Contrast %.2f : 1", contrastRatio))
                                    .font(.caption.bold()).foregroundStyle(foreground)
                            }
                        )
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.secondary.opacity(0.25)))
                    ColorPicker("Foreground Color", selection: $foreground)
                    ColorPicker("Background Color", selection: $background)
                    HStack {
                        badge("AA Text", pass: contrastRatio >= 4.5)
                        badge("AA Large", pass: contrastRatio >= 3.0)
                        badge("AAA Text", pass: contrastRatio >= 7.0)
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Color Formats").font(.headline)
                    formatRow("HEX", hexFG)
                    formatRow("RGB", "rgb(\(Int(fgRGB.r * 255)), \(Int(fgRGB.g * 255)), \(Int(fgRGB.b * 255)))")
                    formatRow("HSL", hslText)
                    formatRow("CMYK", cmykText)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Saved Palettes").font(.headline)
                    HStack {
                        TextField("Palette name", text: $paletteName).textFieldStyle(.roundedBorder)
                        Button("Save Pair") {
                            let bgHex = String(format: "#%02X%02X%02X", Int(bgRGB.r * 255), Int(bgRGB.g * 255), Int(bgRGB.b * 255))
                            store.palettes.insert(SavedPalette(name: paletteName, hexColors: [hexFG, bgHex]), at: 0)
                            Haptics.success()
                        }.buttonStyle(.borderedProminent)
                    }
                    ForEach(store.palettes) { pal in
                        HStack {
                            Text(pal.name).font(.subheadline)
                            Spacer()
                            HStack(spacing: 4) {
                                ForEach(pal.hexColors, id: \.self) { h in
                                    RoundedRectangle(cornerRadius: 4).fill(colorFromHex(h)).frame(width: 24, height: 24)
                                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.secondary.opacity(0.25)))
                                }
                            }
                        }
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func formatRow(_ label: String, _ val: String) -> some View {
        HStack {
            Text(label).font(.caption.bold()).foregroundStyle(.secondary).frame(width: 48, alignment: .leading)
            Text(val).font(.subheadline.monospaced())
            Spacer()
            CopyButton(text: val, label: "").labelStyle(.iconOnly)
        }
    }

    private func badge(_ label: String, pass: Bool) -> some View {
        Text("\(label): \(pass ? "PASS" : "FAIL")")
            .font(.caption2.bold())
            .padding(.horizontal, 8).padding(.vertical, 4)
            .background((pass ? Color.green : Color.red).opacity(0.18), in: Capsule())
            .foregroundStyle(pass ? .green : .red)
    }

    private func extractRGB(_ color: Color) -> (r: Double, g: Double, b: Double) {
        let ui = UIColor(color)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (Double(max(0, min(1, r))), Double(max(0, min(1, g))), Double(max(0, min(1, b))))
    }

    private func relativeLuminance(_ rgb: (r: Double, g: Double, b: Double)) -> Double {
        func ch(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * ch(rgb.r) + 0.7152 * ch(rgb.g) + 0.0722 * ch(rgb.b)
    }

    private func colorFromHex(_ hex: String) -> Color {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var val: UInt64 = 0
        Scanner(string: clean).scanHexInt64(&val)
        return Color(red: Double((val >> 16) & 0xFF) / 255, green: Double((val >> 8) & 0xFF) / 255, blue: Double(val & 0xFF) / 255)
    }
}
