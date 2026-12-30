import Charts
import SwiftUI

struct HabitsView: View {
    @EnvironmentObject private var store: ProductivityStore
    @State private var showAdd = false
    @State private var newName = ""
    @State private var reminderEnabled = false
    @State private var reminderTime = Calendar.current.date(bySettingHour: 20, minute: 0, second: 0, of: Date()) ?? Date()

    private let last28Days: [Date] = {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<28).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }()

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if !store.habits.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Last 7 Days Completions").font(.headline)
                        Chart(last7Stats, id: \.label) { item in
                            BarMark(x: .value("Day", item.label), y: .value("Done", item.count))
                                .foregroundStyle(Color.accentColor.gradient)
                                .cornerRadius(6)
                        }
                        .frame(height: 140)
                    }
                    .omniCard()
                }

                ForEach(store.habits) { habit in
                    let todayKey = HabitItem.dayKey()
                    let isDoneToday = habit.completedDays.contains(todayKey)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Button {
                                Haptics.success()
                                store.toggleHabitToday(habit.id)
                            } label: {
                                Image(systemName: isDoneToday ? "checkmark.circle.fill" : "circle")
                                    .font(.title2)
                                    .foregroundStyle(isDoneToday ? Color.green : Color.secondary)
                            }
                            .buttonStyle(.plain)

                            VStack(alignment: .leading) {
                                Text(habit.name).font(.headline)
                                Text("\(habit.currentStreak()) day streak • \(habit.completedDays.count) total")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(role: .destructive) {
                                NotificationManager.cancel(id: "habit-\(habit.id)")
                                store.habits.removeAll { $0.id == habit.id }
                            } label: {
                                Image(systemName: "trash").font(.caption).foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }

                        // 28-day heat map grid
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 14), spacing: 4) {
                            ForEach(last28Days, id: \.self) { day in
                                let key = HabitItem.dayKey(day)
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(habit.completedDays.contains(key) ? Color.green : Color(uiColor: .tertiarySystemFill))
                                    .frame(height: 16)
                                    .onTapGesture {
                                        Haptics.tap(.light)
                                        store.toggleHabitToday(habit.id, date: day)
                                    }
                            }
                        }
                    }
                    .omniCard()
                }

                if store.habits.isEmpty {
                    EmptyStateCard(systemName: "flame", title: "Build a Streak", message: "Tap + to start tracking daily habits.")
                }
            }
            .padding()
        }
        .omniBackground()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                Form {
                    TextField("Habit name (e.g. Read 20 min)", text: $newName)
                    Toggle("Daily Reminder", isOn: $reminderEnabled)
                    if reminderEnabled {
                        DatePicker("Time", selection: $reminderTime, displayedComponents: .hourAndMinute)
                    }
                }
                .navigationTitle("New Habit")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            let comps = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
                            let h = HabitItem(
                                name: newName,
                                reminderHour: reminderEnabled ? comps.hour : nil,
                                reminderMinute: reminderEnabled ? comps.minute : nil
                            )
                            store.habits.append(h)
                            if reminderEnabled, let hr = comps.hour, let mn = comps.minute {
                                NotificationManager.requestAuthorization()
                                NotificationManager.scheduleDaily(id: "habit-\(h.id)", title: "Habit Reminder", body: h.name, hour: hr, minute: mn)
                            }
                            newName = ""
                            showAdd = false
                        }
                        .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private var last7Stats: [(label: String, count: Int)] {
        let df = DateFormatter()
        df.dateFormat = "E"
        return last28Days.suffix(7).map { d in
            let k = HabitItem.dayKey(d)
            let c = store.habits.filter { $0.completedDays.contains(k) }.count
            return (df.string(from: d), c)
        }
    }
}
