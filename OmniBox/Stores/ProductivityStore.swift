import Foundation

struct NoteItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var body: String
    var folder: String = "General"
    var tags: [String] = []
    var isPinned: Bool = false
    var isArchived: Bool = false
    var updatedAt: Date = Date()
}

enum TaskPriority: Int, CaseIterable, Codable, Identifiable {
    case low = 0, medium = 1, high = 2
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .low: return "Low"
        case .medium: return "Medium"
        case .high: return "High"
        }
    }
}

enum RecurrenceRule: String, CaseIterable, Codable, Identifiable {
    case none = "None", daily = "Daily", weekly = "Weekly", monthly = "Monthly"
    var id: String { rawValue }
}

struct SubtaskItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var isDone: Bool = false
}

struct TaskItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var notes: String = ""
    var priority: TaskPriority = .medium
    var dueDate: Date? = nil
    var isCompleted: Bool = false
    var recurrence: RecurrenceRule = .none
    var subtasks: [SubtaskItem] = []
    var createdAt: Date = Date()
}

struct HabitItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var symbol: String = "checkmark.circle.fill"
    var colorHex: String = "#4F6CF7"
    var completedDays: Set<String> = [] // yyyy-MM-dd
    var reminderHour: Int? = nil
    var reminderMinute: Int? = nil

    func currentStreak(reference: Date = Date()) -> Int {
        let cal = Calendar.current
        var streak = 0
        var day = cal.startOfDay(for: reference)
        if !completedDays.contains(Self.dayKey(day)) {
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = prev
        }
        while completedDays.contains(Self.dayKey(day)) {
            streak += 1
            guard let prev = cal.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }

    static func dayKey(_ date: Date = Date()) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}

struct JournalEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var mood: Int = 3 // 1..5
    var prompt: String = ""
    var text: String = ""
    var gratitude: String = ""
}

struct CountdownEvent: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var targetDate: Date
    var symbol: String = "calendar.badge.clock"
    var colorHex: String = "#8B5CF6"
}

struct SnippetItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var content: String
    var category: String = "Snippet"
    var createdAt: Date = Date()
}

struct PomodoroSession: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var date: Date = Date()
    var minutes: Int
    var label: String = "Focus"
}

@MainActor
final class ProductivityStore: ObservableObject {
    @Published var notes: [NoteItem] = [] { didSet { persist() } }
    @Published var tasks: [TaskItem] = [] { didSet { persist() } }
    @Published var habits: [HabitItem] = [] { didSet { persist() } }
    @Published var journal: [JournalEntry] = [] { didSet { persist() } }
    @Published var countdowns: [CountdownEvent] = [] { didSet { persist() } }
    @Published var snippets: [SnippetItem] = [] { didSet { persist() } }
    @Published var pomodoroSessions: [PomodoroSession] = [] { didSet { persist() } }

    private let directory: URL?
    private var suppressPersist = false

    struct Payload: Codable {
        var notes: [NoteItem]
        var tasks: [TaskItem]
        var habits: [HabitItem]
        var journal: [JournalEntry]
        var countdowns: [CountdownEvent]
        var snippets: [SnippetItem]
        var pomodoroSessions: [PomodoroSession]
    }

    init(directory: URL? = nil, seedDefaults: Bool = true) {
        self.directory = directory
        if let saved = LocalStore.load(Payload.self, from: "productivity", directory: directory) {
            suppressPersist = true
            self.notes = saved.notes
            self.tasks = saved.tasks
            self.habits = saved.habits
            self.journal = saved.journal
            self.countdowns = saved.countdowns
            self.snippets = saved.snippets
            self.pomodoroSessions = saved.pomodoroSessions
            suppressPersist = false
        } else if seedDefaults {
            suppressPersist = true
            self.notes = [
                NoteItem(title: "Welcome to OmniBox", body: "# Everything in one place\n\nUse **Markdown** right here, pin important notes, or organize by folder.\n\n- Swipe actions everywhere\n- 100% local & private\n- Full JSON backup in Settings", folder: "Personal", tags: ["guide"], isPinned: true)
            ]
            self.tasks = [
                TaskItem(title: "Pin your favorite tools on Home", priority: .medium),
                TaskItem(title: "Explore the 8 OmniBox hubs", priority: .low)
            ]
            self.habits = [
                HabitItem(name: "Drink 8 glasses of water", symbol: "drop.fill", colorHex: "#06B6D4"),
                HabitItem(name: "20 min focused reading", symbol: "book.fill", colorHex: "#8B5CF6")
            ]
            self.countdowns = [
                CountdownEvent(title: "New Year", targetDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date(), symbol: "sparkles", colorHex: "#F59E0B")
            ]
            self.snippets = [
                SnippetItem(title: "Email Sign-Off", content: "Best regards,\n— Sent via OmniBox", category: "Snippet")
            ]
            suppressPersist = false
        }
    }

    func exportPayload() -> Payload {
        Payload(notes: notes, tasks: tasks, habits: habits, journal: journal, countdowns: countdowns, snippets: snippets, pomodoroSessions: pomodoroSessions)
    }

    func importPayload(_ payload: Payload) {
        suppressPersist = true
        notes = payload.notes
        tasks = payload.tasks
        habits = payload.habits
        journal = payload.journal
        countdowns = payload.countdowns
        snippets = payload.snippets
        pomodoroSessions = payload.pomodoroSessions
        suppressPersist = false
        persist()
    }

    func toggleTaskCompletion(_ id: UUID) {
        guard let idx = tasks.firstIndex(where: { $0.id == id }) else { return }
        let wasDone = tasks[idx].isCompleted
        tasks[idx].isCompleted.toggle()
        if !wasDone && tasks[idx].recurrence != .none, let due = tasks[idx].dueDate {
            let cal = Calendar.current
            let nextDate: Date?
            switch tasks[idx].recurrence {
            case .daily: nextDate = cal.date(byAdding: .day, value: 1, to: due)
            case .weekly: nextDate = cal.date(byAdding: .day, value: 7, to: due)
            case .monthly: nextDate = cal.date(byAdding: .month, value: 1, to: due)
            case .none: nextDate = nil
            }
            if let nextDate {
                var clone = tasks[idx]
                clone.id = UUID()
                clone.isCompleted = false
                clone.dueDate = nextDate
                clone.subtasks = clone.subtasks.map { SubtaskItem(title: $0.title, isDone: false) }
                tasks.append(clone)
            }
        }
    }

    func toggleHabitToday(_ id: UUID, date: Date = Date()) {
        guard let idx = habits.firstIndex(where: { $0.id == id }) else { return }
        let key = HabitItem.dayKey(date)
        if habits[idx].completedDays.contains(key) {
            habits[idx].completedDays.remove(key)
        } else {
            habits[idx].completedDays.insert(key)
        }
    }

    func addNote(title: String, body: String, folder: String = "General") {
        notes.insert(NoteItem(title: title, body: body, folder: folder), at: 0)
    }

    private func persist() {
        guard !suppressPersist else { return }
        LocalStore.save(exportPayload(), as: "productivity", directory: directory)
    }
}
