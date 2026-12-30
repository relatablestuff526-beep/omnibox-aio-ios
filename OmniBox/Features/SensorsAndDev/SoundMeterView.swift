import AVFoundation
import Charts
import SwiftUI

final class SoundMeterModel: ObservableObject {
    @Published var isListening = false
    @Published var db: Double = 0
    @Published var peakDb: Double = 0
    @Published var avgDb: Double = 0
    @Published var history: [Double] = []
    @Published var errorMsg: String?

    private var recorder: AVAudioRecorder?
    private var timer: Timer?
    private var samples: [Double] = []

    func toggle() {
        isListening ? stop() : start()
    }

    func start() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                guard granted else { self.errorMsg = "Microphone permission required."; return }
                let session = AVAudioSession.sharedInstance()
                do {
                    try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
                    try session.setActive(true)
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("meter.caf")
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatAppleLossless),
                        AVSampleRateKey: 44100.0,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.min.rawValue
                    ]
                    self.recorder = try AVAudioRecorder(url: url, settings: settings)
                    self.recorder?.isMeteringEnabled = true
                    self.recorder?.record()
                    self.isListening = true
                    self.samples.removeAll()
                    self.peakDb = 0
                    self.timer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
                        guard let self, let r = self.recorder else { return }
                        r.updateMeters()
                        let power = r.averagePower(forChannel: 0) // -160..0 dBFS
                        let approxSPL = max(0, min(120, Double(power) + 96.0))
                        self.db = approxSPL
                        self.peakDb = max(self.peakDb, approxSPL)
                        self.samples.append(approxSPL)
                        if self.samples.count > 200 { self.samples.removeFirst() }
                        self.avgDb = self.samples.reduce(0, +) / Double(self.samples.count)
                        self.history.append(approxSPL)
                        if self.history.count > 40 { self.history.removeFirst() }
                    }
                } catch {
                    self.errorMsg = error.localizedDescription
                }
            }
        }
    }

    func stop() {
        timer?.invalidate(); timer = nil
        recorder?.stop(); recorder = nil
        isListening = false
    }
}

struct SoundMeterView: View {
    @StateObject private var meter = SoundMeterModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text(String(format: "%.1f dB", meter.db))
                        .font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(meter.db > 85 ? Color.red : (meter.db > 65 ? Color.orange : Color.green))
                    Text(levelDescription(meter.db)).font(.subheadline).foregroundStyle(.secondary)
                    if let err = meter.errorMsg {
                        Text(err).font(.caption).foregroundStyle(.red)
                    }
                    Button { meter.toggle() } label: {
                        Label(meter.isListening ? "Stop Meter" : "Start Measuring", systemImage: meter.isListening ? "stop.fill" : "mic.fill")
                            .frame(minWidth: 190).padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(meter.isListening ? .red : .accentColor)
                }
                .omniCard(padding: 20)

                HStack(spacing: 10) {
                    MetricTile(title: "Average", value: String(format: "%.1f", meter.avgDb), color: .blue)
                    MetricTile(title: "Peak", value: String(format: "%.1f", meter.peakDb), color: .orange)
                }

                if !meter.history.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Live Rolling History").font(.headline)
                        Chart(Array(meter.history.enumerated()), id: \.offset) { idx, val in
                            AreaMark(x: .value("T", idx), y: .value("dB", val)).foregroundStyle(Color.accentColor.opacity(0.25))
                            LineMark(x: .value("T", idx), y: .value("dB", val)).foregroundStyle(Color.accentColor)
                        }
                        .chartYScale(domain: 0...120)
                        .frame(height: 160)
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
        .onDisappear { meter.stop() }
    }

    private func levelDescription(_ db: Double) -> String {
        switch db {
        case ..<35: return "Quiet room / library"
        case 35..<55: return "Calm office / conversation"
        case 55..<75: return "Busy street / TV"
        case 75..<90: return "Loud traffic / blender"
        default: return "Very loud — protect hearing"
        }
    }
}
