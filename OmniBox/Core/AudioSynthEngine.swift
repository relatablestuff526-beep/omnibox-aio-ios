import AudioToolbox
import AVFoundation
import Foundation

enum WaveShape: String, CaseIterable, Identifiable {
    case sine = "Sine"
    case square = "Square"
    case triangle = "Triangle"
    var id: String { rawValue }
}

enum NoiseType: String, CaseIterable, Identifiable {
    case white = "White"
    case pink = "Pink"
    case brown = "Brown"
    case rain = "Rain"
    var id: String { rawValue }
}

final class AudioSynthEngine: ObservableObject {
    @Published var isPlayingTone = false
    @Published var isPlayingNoise = false

    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var currentFreq: Double = 440.0
    private var currentWave: WaveShape = .sine
    private var currentVolume: Float = 0.25
    private var phase: Double = 0.0

    // Ambient noise state
    private var noiseType: NoiseType = .white
    private var noiseVolume: Float = 0.35
    private var b0 = 0.0, b1 = 0.0, b2 = 0.0, brownLast = 0.0, rainEnv = 0.0

    func startTone(frequency: Double, wave: WaveShape, volume: Float = 0.25) {
        currentFreq = max(40, min(14000, frequency))
        currentWave = wave
        currentVolume = max(0, min(1, volume))
        startNode { [weak self] sampleRate in
            guard let self else { return 0 }
            let inc = 2.0 * .pi * self.currentFreq / sampleRate
            self.phase += inc
            if self.phase > 2.0 * .pi { self.phase -= 2.0 * .pi }
            let s: Double
            switch self.currentWave {
            case .sine: s = sin(self.phase)
            case .square: s = self.phase < .pi ? 1.0 : -1.0
            case .triangle: s = (2.0 / .pi) * asin(sin(self.phase))
            }
            return Float(s) * self.currentVolume
        }
        isPlayingTone = true
        isPlayingNoise = false
    }

    func updateTone(frequency: Double, wave: WaveShape, volume: Float) {
        currentFreq = max(40, min(14000, frequency))
        currentWave = wave
        currentVolume = max(0, min(1, volume))
    }

    func startNoise(type: NoiseType, volume: Float = 0.35) {
        noiseType = type
        noiseVolume = max(0, min(1, volume))
        startNode { [weak self] _ in
            guard let self else { return 0 }
            let white = Double.random(in: -1...1)
            let out: Double
            switch self.noiseType {
            case .white:
                out = white * 0.4
            case .pink:
                self.b0 = 0.997 * self.b0 + white * 0.029
                self.b1 = 0.985 * self.b1 + white * 0.032
                self.b2 = 0.950 * self.b2 + white * 0.048
                out = (self.b0 + self.b1 + self.b2 + white * 0.12) * 0.85
            case .brown:
                self.brownLast = (self.brownLast + 0.02 * white) / 1.02
                out = self.brownLast * 3.2
            case .rain:
                self.rainEnv = self.rainEnv * 0.998 + Double.random(in: 0...1) * 0.002
                self.b0 = 0.96 * self.b0 + white * 0.08
                let drop = Double.random(in: 0...1) > 0.9992 ? Double.random(in: -0.6...0.6) : 0
                out = (self.b0 * (0.6 + self.rainEnv * 0.8) + drop) * 0.9
            }
            return Float(max(-1.0, min(1.0, out))) * self.noiseVolume
        }
        isPlayingNoise = true
        isPlayingTone = false
    }

    func updateNoise(type: NoiseType, volume: Float) {
        noiseType = type
        noiseVolume = max(0, min(1, volume))
    }

    func stop() {
        engine?.stop()
        if let node = sourceNode {
            engine?.detach(node)
        }
        sourceNode = nil
        engine = nil
        isPlayingTone = false
        isPlayingNoise = false
    }

    static func playClick() {
        AudioServicesPlaySystemSound(1104)
    }

    private func startNode(generator: @escaping (Double) -> Float) {
        stop()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, options: [.mixWithOthers])
        try? session.setActive(true)

        let eng = AVAudioEngine()
        let format = eng.outputNode.outputFormat(forBus: 0)
        let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44100.0
        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            for frame in 0..<Int(frameCount) {
                let sample = generator(sampleRate)
                for buffer in abl {
                    let buf = buffer.mData?.assumingMemoryBound(to: Float.self)
                    buf?[frame] = sample
                }
            }
            return noErr
        }
        eng.attach(node)
        eng.connect(node, to: eng.mainMixerNode, format: format)
        try? eng.start()
        self.engine = eng
        self.sourceNode = node
    }

    /// Estimate fundamental frequency via simple normalized autocorrelation.
    static func detectFrequency(samples: [Float], sampleRate: Double) -> Double? {
        guard samples.count >= 512, sampleRate > 0 else { return nil }
        let rms = sqrt(samples.reduce(0) { $0 + Double($1 * $1) } / Double(samples.count))
        guard rms > 0.01 else { return nil }
        let minLag = Int(sampleRate / 1000.0)
        let maxLag = min(samples.count / 2, Int(sampleRate / 65.0))
        guard minLag < maxLag else { return nil }
        var bestLag = minLag
        var bestCorr = -1.0
        for lag in minLag...maxLag {
            var corr = 0.0
            for i in 0..<(samples.count - lag) {
                corr += Double(samples[i] * samples[i + lag])
            }
            if corr > bestCorr {
                bestCorr = corr
                bestLag = lag
            }
        }
        guard bestCorr > 0 else { return nil }
        return sampleRate / Double(bestLag)
    }

    static func noteName(for frequency: Double) -> (note: String, centsOff: Double) {
        let names = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
        guard frequency > 20 else { return ("—", 0) }
        let midi = 69.0 + 12.0 * log2(frequency / 440.0)
        let rounded = midi.rounded()
        let idx = (Int(rounded) % 12 + 12) % 12
        let octave = Int(rounded) / 12 - 1
        let cents = (midi - rounded) * 100.0
        return ("\(names[idx])\(octave)", cents)
    }
}
