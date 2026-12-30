import SwiftUI

struct AmbientNoiseView: View {
    @StateObject private var synth = AudioSynthEngine()
    @State private var type: NoiseType = .rain
    @State private var volume: Double = 0.4
    @State private var sleepMinutes = 0
    @State private var sleepRemaining = 0
    @State private var sleepTimer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 14) {
                    Image(systemName: synth.isPlayingNoise ? "waveform.circle.fill" : "cloud.rain.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(synth.isPlayingNoise ? Color.accentColor : Color.secondary)
                    Text(synth.isPlayingNoise ? "Playing \(type.rawValue) Noise" : "Offline Synthesized Audio")
                        .font(.headline)
                    if sleepRemaining > 0 {
                        Text("Sleep timer: \(HealthEngine.formatDuration(Double(sleepRemaining)))")
                            .font(.caption.monospacedDigit()).foregroundStyle(.orange)
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(NoiseType.allCases) { n in
                            Button {
                                type = n
                                synth.startNoise(type: n, volume: Float(volume))
                                Haptics.select()
                            } label: {
                                Text(n.rawValue).font(.headline).frame(maxWidth: .infinity, minHeight: 54)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(type == n && synth.isPlayingNoise ? .accentColor : Color(uiColor: .secondarySystemFill))
                        }
                    }
                    HStack { Text("Volume"); Slider(value: $volume, in: 0.05...1.0) }
                        .onChange(of: volume) { _, v in
                            if synth.isPlayingNoise { synth.updateNoise(type: type, volume: Float(v)) }
                        }
                    Button(synth.isPlayingNoise ? "Stop Audio" : "Play \(type.rawValue)") {
                        if synth.isPlayingNoise { stopAll() } else { synth.startNoise(type: type, volume: Float(volume)) }
                    }.buttonStyle(.borderedProminent).tint(synth.isPlayingNoise ? .red : .accentColor)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    Text("Sleep Timer").font(.headline)
                    HStack {
                        ForEach([0, 15, 30, 60], id: \.self) { m in
                            Button(m == 0 ? "Off" : "\(m)m") {
                                sleepMinutes = m
                                sleepTimer?.invalidate()
                                sleepRemaining = m * 60
                                if m > 0 {
                                    sleepTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                                        if sleepRemaining > 0 { sleepRemaining -= 1 } else { stopAll() }
                                    }
                                }
                            }.buttonStyle(.bordered).tint(sleepMinutes == m ? .accentColor : .gray).frame(maxWidth: .infinity)
                        }
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
        .onDisappear { stopAll() }
    }

    private func stopAll() {
        sleepTimer?.invalidate(); sleepTimer = nil
        sleepRemaining = 0; sleepMinutes = 0
        synth.stop()
    }
}
