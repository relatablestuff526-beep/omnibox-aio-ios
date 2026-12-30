import AVFoundation
import SwiftUI

final class SpeechSpeaker: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var isSpeaking = false
    private let synth = AVSpeechSynthesizer()

    override init() {
        super.init()
        synth.delegate = self
    }

    func speak(_ text: String, voiceID: String?, rate: Float, pitch: Float) {
        stop()
        let u = AVSpeechUtterance(string: text)
        u.rate = rate
        u.pitchMultiplier = pitch
        if let voiceID, let v = AVSpeechSynthesisVoice(identifier: voiceID) {
            u.voice = v
        }
        isSpeaking = true
        synth.speak(u)
    }

    func stop() {
        synth.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }
}

struct TextToSpeechView: View {
    @StateObject private var speaker = SpeechSpeaker()
    @State private var text = "Welcome to OmniBox! Type or paste anything here and tap Speak to hear it read aloud offline."
    @State private var rate: Float = AVSpeechUtteranceDefaultSpeechRate
    @State private var pitch: Float = 1.0
    @State private var selectedVoiceID: String = AVSpeechSynthesisVoice(language: "en-US")?.identifier ?? ""

    private var voices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix("en") }.prefix(12).map { $0 }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Text to Read").font(.headline)
                    TextEditor(text: $text)
                        .frame(minHeight: 160)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.25)))
                    Picker("Voice", selection: $selectedVoiceID) {
                        ForEach(voices, id: \.identifier) { v in
                            Text("\(v.name) (\(v.language))").tag(v.identifier)
                        }
                    }
                    HStack { Text("Speed"); Spacer(); Text(String(format: "%.2f", rate)) }
                    Slider(value: $rate, in: 0.15...0.75)
                    HStack { Text("Pitch"); Spacer(); Text(String(format: "%.2f", pitch)) }
                    Slider(value: $pitch, in: 0.5...1.8)
                    HStack {
                        Button {
                            speaker.speak(text, voiceID: selectedVoiceID, rate: rate, pitch: pitch)
                        } label: {
                            Label("Speak", systemImage: "play.fill").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        Button { speaker.stop() } label: {
                            Label("Stop", systemImage: "stop.fill")
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
        .onDisappear { speaker.stop() }
    }
}
