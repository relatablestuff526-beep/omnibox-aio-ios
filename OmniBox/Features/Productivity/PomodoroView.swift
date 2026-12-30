import Charts
import SwiftUI

struct PomodoroView: View {
    enum Phase: String { case focus = "Focus", shortBreak = "Short Break", longBreak = "Long Break" }

    @EnvironmentObject private var store: ProductivityStore
    @StateObject private var noise = AudioSynthEngine()
    @State private var phase: Phase = .focus
    @State private var focusMinutes = 25
    @State private var shortMinutes = 5
    @State private var longMinutes = 15
    @State private var remaining: Int = 25 * 60
    @State private var running = false
    @State private var completedRounds = 0
    @State private var ambientOn = false
    @State private var timer: Timer?

    private var totalSeconds: Int {
        switch phase {
        case .focus: return focusMinutes * 60
        case .shortBreak: return shortMinutes * 60
        case .longBreak: return longMinutes * 60
        }
    }

    private var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return 1.0 - Double(remaining) / Double(totalSeconds)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Picker("Phase", selection: $phase) {
                    Text("Focus").tag(Phase.focus)
                    Text("Short").tag(Phase.shortBreak)
                    Text("Long").tag(Phase.longBreak)
                }
                .pickerStyle(.segmented)
                .onChange(of: phase) { _, _ in resetTimer() }

                ZStack {
                    Circle().stroke(Color(uiColor: .tertiarySystemFill), lineWidth: 16)
                    Circle()
                        .trim(from: 0, to: max(0.001, progress))
                        .stroke(phaseColor.gradient, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.linear(duration: 0.4), value: progress)
                    VStack(spacing: 6) {
                        Text(phase.rawValue).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Text(formatTime(remaining))
                            .font(.system(size: 52, weight: .bold, design: .rounded).monospacedDigit())
                        Text("Rounds: \(completedRounds)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 240, height: 240)
                .padding(.vertical, 8)

                HStack(spacing: 16) {
                    Button(action: resetTimer) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.title3).frame(width: 52, height: 52)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())

                    Button {
                        running ? pause() : start()
                    } label: {
                        Label(running ? "Pause" : "Start", systemImage: running ? "pause.fill" : "play.fill")
                            .font(.headline)
                            .frame(minWidth: 140)
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(phaseColor)

                    Button {
                        ambientOn.toggle()
                        if ambientOn { noise.startNoise(type: .rain, volume: 0.25) } else { noise.stop() }
                    } label: {
                        Image(systemName: ambientOn ? "cloud.rain.fill" : "speaker.slash")
                            .font(.title3).frame(width: 52, height: 52)
                    }
                    .buttonStyle(.bordered)
                    .clipShape(Circle())
                }

                VStack(alignment: .leading, spacing: 10) {
                    Stepper("Focus: \(focusMinutes) min", value: $focusMinutes, in: 5...90, step: 5)
                    Stepper("Short break: \(shortMinutes) min", value: $shortMinutes, in: 1...30)
                    Stepper("Long break: \(longMinutes) min", value: $longMinutes, in: 5...60, step: 5)
                }
                .onChange(of: focusMinutes) { _, _ in if !running && phase == .focus { remaining = focusMinutes * 60 } }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    let todayMin = store.pomodoroSessions
                        .filter { Calendar.current.isDateInToday($0.date) }
                        .reduce(0) { $0 + $1.minutes }
                    HStack {
                        Text("Focus History").font(.headline)
                        Spacer()
                        Text("\(todayMin) min today").font(.caption).foregroundStyle(.secondary)
                    }
                    if store.pomodoroSessions.isEmpty {
                        Text("Complete a session to track your focus streak.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Chart(last7FocusDays, id: \.day) { item in
                            BarMark(x: .value("Day", item.day), y: .value("Minutes", item.minutes))
                                .foregroundStyle(Color.indigo.gradient)
                                .cornerRadius(6)
                        }
                        .frame(height: 130)
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
        .onDisappear {
            pause()
            noise.stop()
        }
    }

    private var phaseColor: Color {
        switch phase {
        case .focus: return .indigo
        case .shortBreak: return .green
        case .longBreak: return .teal
        }
    }

    private var last7FocusDays: [(day: String, minutes: Int)] {
        let cal = Calendar.current
        let df = DateFormatter(); df.dateFormat = "E"
        return (0..<7).reversed().compactMap { offset -> (String, Int)? in
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let mins = store.pomodoroSessions.filter { cal.isDate($0.date, inSameDayAs: d) }.reduce(0) { $0 + $1.minutes }
            return (df.string(from: d), mins)
        }
    }

    private func start() {
        running = true
        Haptics.tap(.medium)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if remaining > 0 {
                remaining -= 1
            } else {
                completePhase()
            }
        }
    }

    private func pause() {
        running = false
        timer?.invalidate()
        timer = nil
    }

    private func resetTimer() {
        pause()
        remaining = totalSeconds
    }

    private func completePhase() {
        pause()
        Haptics.success()
        AudioSynthEngine.playClick()
        if phase == .focus {
            completedRounds += 1
            store.pomodoroSessions.append(PomodoroSession(minutes: focusMinutes, label: "Focus"))
            phase = completedRounds % 4 == 0 ? .longBreak : .shortBreak
        } else {
            phase = .focus
        }
        remaining = totalSeconds
    }

    private func formatTime(_ sec: Int) -> String {
        String(format: "%02d:%02d", sec / 60, sec % 60)
    }
}
