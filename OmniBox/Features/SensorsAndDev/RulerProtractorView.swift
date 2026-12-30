import SwiftUI

struct RulerProtractorView: View {
    @State private var metric = true
    @State private var angleDeg: Double = 45

    // Approximate logical points per cm on iPhones (~163 pt/inch => ~64.17 pt/cm)
    private let ptPerInch: CGFloat = 163.0
    private var ptPerCm: CGFloat { ptPerInch / 2.54 }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Unit", selection: $metric) {
                    Text("cm / mm").tag(true)
                    Text("Inches").tag(false)
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text("On-Screen Edge Ruler (approximate calibration)").font(.caption).foregroundStyle(.secondary)
                    Canvas { ctx, size in
                        let step = metric ? ptPerCm / 10 : ptPerInch / 8
                        let majorEvery = metric ? 10 : 8
                        var idx = 0
                        var y: CGFloat = 8
                        while y < size.height - 8 {
                            let isMajor = idx % majorEvery == 0
                            let isHalf = idx % (majorEvery / 2) == 0
                            let len: CGFloat = isMajor ? 42 : (isHalf ? 28 : 16)
                            var p = Path()
                            p.move(to: CGPoint(x: 0, y: y))
                            p.addLine(to: CGPoint(x: len, y: y))
                            ctx.stroke(p, with: .color(.primary), lineWidth: isMajor ? 2 : 1)
                            if isMajor {
                                let label = metric ? "\(idx / 10) cm" : "\(idx / 8)\""
                                ctx.draw(Text(label).font(.caption2.bold()), at: CGPoint(x: 68, y: y))
                            }
                            idx += 1
                            y += step
                        }
                    }
                    .frame(height: 320)
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                }
                .omniCard()

                VStack(spacing: 10) {
                    Text("Touch Protractor: \(Int(angleDeg.rounded()))°").font(.headline.monospacedDigit())
                    ZStack {
                        Circle().trim(from: 0.5, to: 1.0)
                            .stroke(Color.secondary.opacity(0.3), lineWidth: 12)
                        Circle().trim(from: 0.5, to: 0.5 + (angleDeg / 360.0))
                            .stroke(Color.accentColor, lineWidth: 12)
                        Rectangle()
                            .fill(Color.orange)
                            .frame(width: 96, height: 4)
                            .offset(x: -48)
                            .rotationEffect(.degrees(angleDeg))
                    }
                    .frame(width: 220, height: 220)
                    .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                        let dx = g.location.x - 110
                        let dy = g.location.y - 110
                        let rad = atan2(-dy, -dx)
                        var deg = rad * 180 / .pi
                        if deg < 0 { deg = 0 }
                        if deg > 180 { deg = 180 }
                        angleDeg = deg
                    })
                    Slider(value: $angleDeg, in: 0...180, step: 1)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
