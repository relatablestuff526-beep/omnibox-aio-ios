import SwiftUI

struct IntervalTimerView: View {
    enum Stage: String { case warmup = "Warm-Up", work = "WORK", rest = "Rest", done = "Done!" }

    @State private var warmup = 10
    @State private var work = 20
    @State private var rest = 10
    @State private var rounds = 8

    @State private var stage: Stage = .warmup
    @State private var currentRound = 1
    @State private var remaining = 10
    @State private var running = false
    @State private var timer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text(stage.rawValue).font(.headline).foregroundStyle(stageColor)
                    Text("\(remaining)").font(.system(size: 76, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(stageColor)
                    Text("Round \(currentRound) / \(rounds)").font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .background(stageColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 24))

                HStack(spacing: 14) {
                    Button(running ? "Pause" : "Start") {
                        running ? pause() : start()
                    }.buttonStyle(.borderedProminent).tint(stageColor).frame(maxWidth: .infinity)
                    Button("Reset") { reset() }.buttonStyle(.bordered)
                }

                VStack(spacing: 8) {
                    Stepper("Warm-up: \(warmup)s", value: $warmup, in: 0...120, step: 5)
                    Stepper("Work: \(work)s", value: $work, in: 5...300, step: 5)
                    Stepper("Rest: \(rest)s", value: $rest, in: 5...180, step: 5)
                    Stepper("Rounds: \(rounds)", value: $rounds, in: 1...30)
                    HStack {
                        Button("Tabata (20/10×8)") { warmup = 10; work = 20; rest = 10; rounds = 8; reset() }
                        Button("HIIT (40/20×10)") { warmup = 15; work = 40; rest = 20; rounds = 10; reset() }
                    }.font(.caption).buttonStyle(.bordered)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
        .onDisappear { pause() }
    }

    private var stageColor: Color {
        switch stage {
        case .warmup: return .blue
        case .work: return .red
        case .rest: return .green
        case .done: return .purple
        }
    }

    private func start() {
        if stage == .done { reset() }
        running = true
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if remaining > 1 {
                remaining -= 1
                if remaining <= 3 { AudioSynthEngine.playClick() }
            } else {
                advance()
            }
        }
    }

    private func advance() {
        Haptics.tap(.heavy)
        AudioSynthEngine.playClick()
        switch stage {
        case .warmup:
            stage = .work; remaining = work
        case .work:
            if currentRound >= rounds {
                stage = .done; remaining = 0; pause(); Haptics.success()
            } else {
                stage = .rest; remaining = rest
            }
        case .rest:
            currentRound += 1; stage = .work; remaining = work
        case .done:
            pause()
        }
    }

    private func pause() {
        running = false; timer?.invalidate(); timer = nil
    }

    private func reset() {
        pause()
        currentRound = 1
        stage = warmup > 0 ? .warmup : .work
        remaining = warmup > 0 ? warmup : work
    }
}
