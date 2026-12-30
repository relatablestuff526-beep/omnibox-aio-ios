import CoreMotion
import SwiftUI

struct LevelClinometerView: View {
    @State private var motion = CMMotionManager()
    @State private var pitchDeg: Double = 0
    @State private var rollDeg: Double = 0
    @State private var zeroPitch: Double = 0
    @State private var zeroRoll: Double = 0
    @State private var wasLevel = false

    private var calPitch: Double { pitchDeg - zeroPitch }
    private var calRoll: Double { rollDeg - zeroRoll }
    private var isLevel: Bool { abs(calPitch) < 0.8 && abs(calRoll) < 0.8 }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                ZStack {
                    Circle().fill(isLevel ? Color.green.opacity(0.2) : Color(uiColor: .secondarySystemBackground))
                    Circle().stroke(isLevel ? Color.green : Color.secondary.opacity(0.3), lineWidth: 4)
                    Circle().stroke(Color.secondary.opacity(0.2), lineWidth: 1).frame(width: 70, height: 70)
                    Circle()
                        .fill(isLevel ? Color.green : Color.accentColor)
                        .frame(width: 36, height: 36)
                        .offset(
                            x: max(-88, min(88, CGFloat(calRoll) * 2.2)),
                            y: max(-88, min(88, CGFloat(calPitch) * 2.2))
                        )
                        .animation(.easeOut(duration: 0.08), value: calRoll)
                }
                .frame(width: 240, height: 240)

                HStack(spacing: 10) {
                    MetricTile(title: "Pitch", value: String(format: "%+.1f°", calPitch), color: isLevel ? .green : .accentColor)
                    MetricTile(title: "Roll", value: String(format: "%+.1f°", calRoll), color: isLevel ? .green : .orange)
                }

                HStack(spacing: 12) {
                    Button("Calibrate Zero") {
                        zeroPitch = pitchDeg
                        zeroRoll = rollDeg
                        Haptics.success()
                    }.buttonStyle(.borderedProminent)
                    Button("Reset") {
                        zeroPitch = 0; zeroRoll = 0
                    }.buttonStyle(.bordered)
                }

                if !motion.isDeviceMotionAvailable {
                    Text("Live gyroscope unavailable on Simulator — works on physical iPhone hardware.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .padding()
        }
        .omniBackground()
        .onAppear {
            guard motion.isDeviceMotionAvailable else { return }
            motion.deviceMotionUpdateInterval = 0.05
            motion.startDeviceMotionUpdates(to: .main) { data, _ in
                guard let att = data?.attitude else { return }
                pitchDeg = att.pitch * 180 / .pi
                rollDeg = att.roll * 180 / .pi
                let lvl = isLevel
                if lvl && !wasLevel { Haptics.tap(.rigid) }
                wasLevel = lvl
            }
        }
        .onDisappear { motion.stopDeviceMotionUpdates() }
    }
}
