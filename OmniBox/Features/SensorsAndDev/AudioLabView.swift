import AVFoundation
import SwiftUI

final class PitchTunerModel: ObservableObject {
    @Published var isListening = false
    @Published var frequency: Double = 0
    @Published var note: String = "—"
    @Published var cents: Double = 0
    @Published var errorMsg: String?

    private var engine: AVAudioEngine?

    func toggle() { isListening ? stop() : start() }

    func start() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                guard granted else { self.errorMsg = "Microphone permission required."; return }
                do {
                    let session = AVAudioSession.sharedInstance()
                    try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker])
                    try session.setActive(true)
                    let eng = AVAudioEngine()
                    let input = eng.inputNode
                    let fmt = input.outputFormat(forBus: 0)
                    guard fmt.sampleRate > 0 else {
                        self.errorMsg = "Audio input unavailable (Simulator)."
                        return
                    }
                    input.installTap(onBus: 0, bufferSize: 2048, format: fmt) { [weak self] buffer, _ in
                        guard let ptr = buffer.floatChannelData?[0] else { return }
                        let count = Int(buffer.frameLength)
                        let arr = Array(UnsafeBufferPointer(start: ptr, count: count))
                        if let freq = AudioSynthEngine.detectFrequency(samples: arr, sampleRate: fmt.sampleRate) {
                            let nn = AudioSynthEngine.noteName(for: freq)
                            DispatchQueue.main.async {
                                self?.frequency = freq
                                self?.note = nn.note
                                self?.cents = nn.centsOff
                            }
                        }
                    }
                    try eng.start()
                    self.engine = eng
                    self.isListening = true
                    self.errorMsg = nil
                } catch {
                    self.errorMsg = error.localizedDescription
                }
            }
        }
    }

    func stop() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        isListening = false
    }
}

struct AudioLabView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case tone = "Tone Gen", metro = "Metronome", tuner = "Tuner"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .tone
    @StateObject private var synth = AudioSynthEngine()
    @StateObject private var tuner = PitchTunerModel()

    @State private var freq: Double = 440
    @State private var wave: WaveShape = .sine
    @State private var vol: Double = 0.25

    @State private var bpm: Double = 120
    @State private var metroOn = false
    @State private var beatPulse = false
    @State private var metroTimer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Tool", selection: $mode) {
                    ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                }.pickerStyle(.segmented)

                switch mode {
                case .tone:
                    VStack(spacing: 14) {
                        Text("\(Int(freq)) Hz").font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
                        Text("Note: \(AudioSynthEngine.noteName(for: freq).note)").foregroundStyle(.secondary)
                        Slider(value: $freq, in: 80...2000, step: 1)
                            .onChange(of: freq) { _, f in if synth.isPlayingTone { synth.updateTone(frequency: f, wave: wave, volume: Float(vol)) } }
                        Picker("Wave", selection: $wave) {
                            ForEach(WaveShape.allCases) { w in Text(w.rawValue).tag(w) }
                        }.pickerStyle(.segmented)
                        .onChange(of: wave) { _, w in if synth.isPlayingTone { synth.updateTone(frequency: freq, wave: w, volume: Float(vol)) } }
                        HStack { Text("Volume"); Slider(value: $vol, in: 0.05...0.8) }
                            .onChange(of: vol) { _, v in if synth.isPlayingTone { synth.updateTone(frequency: freq, wave: wave, volume: Float(v)) } }
                        Button {
                            if synth.isPlayingTone { synth.stop() } else { synth.startTone(frequency: freq, wave: wave, volume: Float(vol)) }
                        } label: {
                            Label(synth.isPlayingTone ? "Stop Tone" : "Play Tone", systemImage: synth.isPlayingTone ? "stop.fill" : "play.fill")
                                .frame(minWidth: 180).padding(.vertical, 8)
                        }.buttonStyle(.borderedProminent).tint(synth.isPlayingTone ? .red : .accentColor)
                        HStack {
                            ForEach([220, 440, 523, 659], id: \.self) { f in
                                Button("\(f) Hz") { freq = Double(f) }.buttonStyle(.bordered).controlSize(.small)
                            }
                        }
                    }.omniCard()

                case .metro:
                    VStack(spacing: 18) {
                        Circle()
                            .fill(beatPulse ? Color.accentColor : Color.secondary.opacity(0.25))
                            .frame(width: 96, height: 96)
                            .scaleEffect(beatPulse ? 1.15 : 0.92)
                            .animation(.easeOut(duration: 0.1), value: beatPulse)
                        Text("\(Int(bpm)) BPM").font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
                        Slider(value: $bpm, in: 40...220, step: 1)
                            .onChange(of: bpm) { _, _ in if metroOn { startMetro() } }
                        Button {
                            if metroOn { stopMetro() } else { startMetro() }
                        } label: {
                            Label(metroOn ? "Stop Metronome" : "Start Metronome", systemImage: metroOn ? "stop.fill" : "metronome.fill")
                                .frame(minWidth: 200).padding(.vertical, 8)
                        }.buttonStyle(.borderedProminent).tint(metroOn ? .red : .accentColor)
                    }.omniCard()

                case .tuner:
                    VStack(spacing: 14) {
                        Text(tuner.note).font(.system(size: 68, weight: .bold, design: .rounded))
                            .foregroundStyle(abs(tuner.cents) < 6 && tuner.frequency > 0 ? Color.green : Color.primary)
                        Text(tuner.frequency > 0 ? String(format: "%.1f Hz (%+.0f cents)", tuner.frequency, tuner.cents) : "Listening for pitch…")
                            .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                        Slider(value: .constant(max(-50, min(50, tuner.cents))), in: -50...50).disabled(true)
                        if let err = tuner.errorMsg { Text(err).font(.caption).foregroundStyle(.red) }
                        Button { tuner.toggle() } label: {
                            Label(tuner.isListening ? "Stop Tuner" : "Start Tuner", systemImage: tuner.isListening ? "stop.fill" : "mic.fill")
                                .frame(minWidth: 180).padding(.vertical, 8)
                        }.buttonStyle(.borderedProminent).tint(tuner.isListening ? .red : .accentColor)
                    }.omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
        .onDisappear { synth.stop(); tuner.stop(); stopMetro() }
    }

    private func startMetro() {
        stopMetro()
        metroOn = true
        let interval = 60.0 / max(40, bpm)
        fireBeat()
        metroTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { _ in fireBeat() }
    }

    private func fireBeat() {
        beatPulse = true
        AudioSynthEngine.playClick()
        Haptics.tap(.medium)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { beatPulse = false }
    }

    private func stopMetro() {
        metroTimer?.invalidate(); metroTimer = nil
        metroOn = false
        beatPulse = false
    }
}
