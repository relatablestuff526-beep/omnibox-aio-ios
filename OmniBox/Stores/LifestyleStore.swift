import Foundation

struct AlarmItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var label: String
    var hour: Int
    var minute: Int
    var isEnabled: Bool = true
}

struct TimerPreset: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var label: String
    var seconds: Int
}

struct WorldCity: Identifiable, Codable, Hashable {
    var id: String { identifier }
    var name: String
    var identifier: String
}

struct VoiceMemoItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var filename: String
    var duration: TimeInterval
    var createdAt: Date = Date()
    var transcript: String = ""
}

@MainActor
final class LifestyleStore: ObservableObject {
    @Published var waterGoalMl: Int = 2500 { didSet { persist() } }
    @Published var waterLog: [String: Int] = [:] { didSet { persist() } }
    @Published var alarms: [AlarmItem] = [] { didSet { persist() } }
    @Published var timerPresets: [TimerPreset] = [] { didSet { persist() } }
    @Published var worldCities: [WorldCity] = [] { didSet { persist() } }
    @Published var voiceMemos: [VoiceMemoItem] = [] { didSet { persist() } }
    @Published var bestScore2048: Int = 0 { didSet { persist() } }
    @Published var bestSnakeScore: Int = 0 { didSet { persist() } }
    @Published var bestReactionMs: Int = 0 { didSet { persist() } }

    private let directory: URL?
    private var suppressPersist = false

    struct Payload: Codable {
        var waterGoalMl: Int
        var waterLog: [String: Int]
        var alarms: [AlarmItem]
        var timerPresets: [TimerPreset]
        var worldCities: [WorldCity]
        var voiceMemos: [VoiceMemoItem]
        var bestScore2048: Int
        var bestSnakeScore: Int
        var bestReactionMs: Int
    }

    init(directory: URL? = nil, seedDefaults: Bool = true) {
        self.directory = directory
        if let saved = LocalStore.load(Payload.self, from: "lifestyle", directory: directory) {
            suppressPersist = true
            waterGoalMl = saved.waterGoalMl
            waterLog = saved.waterLog
            alarms = saved.alarms
            timerPresets = saved.timerPresets
            worldCities = saved.worldCities
            voiceMemos = saved.voiceMemos
            bestScore2048 = saved.bestScore2048
            bestSnakeScore = saved.bestSnakeScore
            bestReactionMs = saved.bestReactionMs
            suppressPersist = false
        } else if seedDefaults {
            suppressPersist = true
            timerPresets = [
                TimerPreset(label: "Tea", seconds: 180),
                TimerPreset(label: "Pasta", seconds: 600),
                TimerPreset(label: "Power Nap", seconds: 1200)
            ]
            worldCities = [
                WorldCity(name: "New York", identifier: "America/New_York"),
                WorldCity(name: "London", identifier: "Europe/London"),
                WorldCity(name: "Tokyo", identifier: "Asia/Tokyo"),
                WorldCity(name: "Sydney", identifier: "Australia/Sydney")
            ]
            alarms = [
                AlarmItem(label: "Morning Alarm", hour: 7, minute: 30, isEnabled: false)
            ]
            suppressPersist = false
        }
    }

    var todayWaterMl: Int {
        waterLog[HabitItem.dayKey()] ?? 0
    }

    func addWater(_ ml: Int) {
        let key = HabitItem.dayKey()
        waterLog[key] = max(0, (waterLog[key] ?? 0) + ml)
    }

    func exportPayload() -> Payload {
        Payload(
            waterGoalMl: waterGoalMl,
            waterLog: waterLog,
            alarms: alarms,
            timerPresets: timerPresets,
            worldCities: worldCities,
            voiceMemos: voiceMemos,
            bestScore2048: bestScore2048,
            bestSnakeScore: bestSnakeScore,
            bestReactionMs: bestReactionMs
        )
    }

    func importPayload(_ payload: Payload) {
        suppressPersist = true
        waterGoalMl = payload.waterGoalMl
        waterLog = payload.waterLog
        alarms = payload.alarms
        timerPresets = payload.timerPresets
        worldCities = payload.worldCities
        voiceMemos = payload.voiceMemos
        bestScore2048 = payload.bestScore2048
        bestSnakeScore = payload.bestSnakeScore
        bestReactionMs = payload.bestReactionMs
        suppressPersist = false
        persist()
    }

    private func persist() {
        guard !suppressPersist else { return }
        LocalStore.save(exportPayload(), as: "lifestyle", directory: directory)
    }
}
