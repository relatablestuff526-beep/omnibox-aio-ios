import AVFoundation
import Speech
import SwiftUI

final class VoiceRecorderModel: NSObject, ObservableObject, AVAudioRecorderDelegate, AVAudioPlayerDelegate {
    @Published var isRecording = false
    @Published var playingID: UUID?
    @Published var elapsed: TimeInterval = 0
    @Published var errorMsg: String?

    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var currentFilename: String?

    static var memosDir: URL {
        let dir = LocalStore.defaultDirectory.appendingPathComponent("VoiceMemos", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func startRecording() {
        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                guard granted else { self.errorMsg = "Microphone permission denied."; return }
                let name = "memo_\(UUID().uuidString).m4a"
                let url = Self.memosDir.appendingPathComponent(name)
                let session = AVAudioSession.sharedInstance()
                do {
                    try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    try session.setActive(true)
                    let settings: [String: Any] = [
                        AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                        AVSampleRateKey: 44100,
                        AVNumberOfChannelsKey: 1,
                        AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
                    ]
                    self.recorder = try AVAudioRecorder(url: url, settings: settings)
                    self.recorder?.delegate = self
                    self.recorder?.record()
                    self.currentFilename = name
                    self.elapsed = 0
                    self.isRecording = true
                    self.errorMsg = nil
                    self.timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
                        self?.elapsed = self?.recorder?.currentTime ?? 0
                    }
                } catch {
                    self.errorMsg = "Recording unavailable: \(error.localizedDescription)"
                }
            }
        }
    }

    func stopRecording() -> (filename: String, duration: TimeInterval)? {
        timer?.invalidate()
        timer = nil
        let dur = recorder?.currentTime ?? elapsed
        recorder?.stop()
        recorder = nil
        isRecording = false
        guard let fn = currentFilename else { return nil }
        currentFilename = nil
        return (fn, dur)
    }

    func togglePlay(_ item: VoiceMemoItem) {
        if playingID == item.id {
            player?.stop()
            playingID = nil
            return
        }
        let url = Self.memosDir.appendingPathComponent(item.filename)
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.delegate = self
            player?.play()
            playingID = item.id
        } catch {
            errorMsg = "Playback error: \(error.localizedDescription)"
        }
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { self.playingID = nil }
    }

    func transcribe(_ item: VoiceMemoItem, completion: @escaping (String) -> Void) {
        SFSpeechRecognizer.requestAuthorization { status in
            guard status == .authorized else {
                DispatchQueue.main.async { completion("Speech permission not granted.") }
                return
            }
            guard let rec = SFSpeechRecognizer(), rec.isAvailable else {
                DispatchQueue.main.async { completion("Speech recognizer unavailable.") }
                return
            }
            let url = Self.memosDir.appendingPathComponent(item.filename)
            let req = SFSpeechURLRecognitionRequest(url: url)
            req.requiresOnDeviceRecognition = false
            rec.recognitionTask(with: req) { res, err in
                if let res, res.isFinal {
                    DispatchQueue.main.async { completion(res.bestTranscription.formattedString) }
                } else if let err {
                    DispatchQueue.main.async { completion("Transcript failed: \(err.localizedDescription)") }
                }
            }
        }
    }
}

struct VoiceMemosView: View {
    @EnvironmentObject private var store: LifestyleStore
    @StateObject private var rec = VoiceRecorderModel()

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Text(HealthEngine.formatDuration(rec.elapsed))
                    .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                if let err = rec.errorMsg {
                    Text(err).font(.caption).foregroundStyle(.red)
                }
                Button {
                    if rec.isRecording {
                        if let res = rec.stopRecording() {
                            let item = VoiceMemoItem(title: "Memo \(store.voiceMemos.count + 1)", filename: res.filename, duration: res.duration)
                            store.voiceMemos.insert(item, at: 0)
                            Haptics.success()
                        }
                    } else {
                        rec.startRecording()
                        Haptics.tap(.heavy)
                    }
                } label: {
                    Label(rec.isRecording ? "Stop Recording" : "Record Memo", systemImage: rec.isRecording ? "stop.fill" : "mic.fill")
                        .frame(minWidth: 180).padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(rec.isRecording ? .red : .accentColor)
            }
            .padding()
            .frame(maxWidth: .infinity)
            .omniCard(padding: 16)
            .padding()

            List {
                if store.voiceMemos.isEmpty {
                    EmptyStateCard(systemName: "waveform", title: "No Memos", message: "Record audio notes and optionally transcribe them with Speech Recognition.")
                } else {
                    ForEach(store.voiceMemos) { memo in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Button { rec.togglePlay(memo) } label: {
                                    Image(systemName: rec.playingID == memo.id ? "stop.circle.fill" : "play.circle.fill")
                                        .font(.title2)
                                }
                                .buttonStyle(.plain)
                                VStack(alignment: .leading) {
                                    Text(memo.title).font(.headline)
                                    Text("\(HealthEngine.formatDuration(memo.duration)) • \(memo.createdAt.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button("Transcribe") {
                                    rec.transcribe(memo) { text in
                                        if let idx = store.voiceMemos.firstIndex(where: { $0.id == memo.id }) {
                                            store.voiceMemos[idx].transcript = text
                                        }
                                    }
                                }
                                .font(.caption).buttonStyle(.bordered).controlSize(.small)
                            }
                            if !memo.transcript.isEmpty {
                                Text(memo.transcript).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                let url = VoiceRecorderModel.memosDir.appendingPathComponent(memo.filename)
                                try? FileManager.default.removeItem(at: url)
                                store.voiceMemos.removeAll { $0.id == memo.id }
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
        }
        .omniBackground()
    }
}
