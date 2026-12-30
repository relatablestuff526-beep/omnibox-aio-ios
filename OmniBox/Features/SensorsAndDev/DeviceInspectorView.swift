import CoreMotion
import SwiftUI
import UIKit

struct DeviceInspectorView: View {
    @State private var motion = CMMotionManager()
    @State private var accel: (Double, Double, Double) = (0, 0, 0)
    @State private var gyro: (Double, Double, Double) = (0, 0, 0)
    @State private var batteryPct: String = "—"
    @State private var batteryState: String = "Unknown"
    @State private var storageText: String = "—"

    var body: some View {
        List {
            Section("System") {
                LabeledContent("Device Model", value: UIDevice.current.model)
                LabeledContent("System", value: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
                LabeledContent("Processor Cores", value: "\(ProcessInfo.processInfo.processorCount)")
                LabeledContent("Physical RAM", value: String(format: "%.1f GB", Double(ProcessInfo.processInfo.physicalMemory) / 1_073_741_824))
                LabeledContent("Thermal State", value: thermalLabel)
                LabeledContent("Low Power Mode", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "On" : "Off")
            }

            Section("Battery & Storage") {
                LabeledContent("Battery Level", value: batteryPct)
                LabeledContent("Battery State", value: batteryState)
                LabeledContent("Storage (Free / Total)", value: storageText)
                LabeledContent("Screen Scale", value: "\(Int(UIScreen.main.scale))x")
                LabeledContent("Screen Points", value: "\(Int(UIScreen.main.bounds.width)) × \(Int(UIScreen.main.bounds.height))")
            }

            Section("Live Motion Sensors") {
                LabeledContent("Accelerometer", value: String(format: "x:%.2f y:%.2f z:%.2f", accel.0, accel.1, accel.2))
                LabeledContent("Gyroscope", value: String(format: "x:%.2f y:%.2f z:%.2f", gyro.0, gyro.1, gyro.2))
                if !motion.isAccelerometerAvailable {
                    Text("Hardware sensors unavailable on Simulator.").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let lvl = UIDevice.current.batteryLevel
            batteryPct = lvl >= 0 ? "\(Int(lvl * 100))%" : "Simulator / Unknown"
            switch UIDevice.current.batteryState {
            case .charging: batteryState = "Charging"
            case .full: batteryState = "Full"
            case .unplugged: batteryState = "Unplugged"
            default: batteryState = "Unknown"
            }
            storageText = fetchStorage()

            if motion.isAccelerometerAvailable {
                motion.accelerometerUpdateInterval = 0.2
                motion.startAccelerometerUpdates(to: .main) { d, _ in
                    if let a = d?.acceleration { accel = (a.x, a.y, a.z) }
                }
            }
            if motion.isGyroAvailable {
                motion.gyroUpdateInterval = 0.2
                motion.startGyroUpdates(to: .main) { d, _ in
                    if let r = d?.rotationRate { gyro = (r.x, r.y, r.z) }
                }
            }
        }
        .onDisappear {
            motion.stopAccelerometerUpdates()
            motion.stopGyroUpdates()
        }
    }

    private var thermalLabel: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "Nominal"
        case .fair: return "Fair"
        case .serious: return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    private func fetchStorage() -> String {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        guard let vals = try? home.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]),
              let total = vals.volumeTotalCapacity,
              let free = vals.volumeAvailableCapacityForImportantUsage else { return "Unavailable" }
        let fmt = ByteCountFormatter()
        fmt.allowedUnits = [.useGB]
        fmt.countStyle = .file
        return "\(fmt.string(fromByteCount: free)) / \(fmt.string(fromByteCount: Int64(total)))"
    }
}
