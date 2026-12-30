import SwiftUI

struct TasksView: View {
    enum SmartList: String, CaseIterable, Identifiable {
        case all = "Open", today = "Today", upcoming = "Upcoming", done = "Done"
        var id: String { rawValue }
    }

    @EnvironmentObject private var store: ProductivityStore
    @State private var filter: SmartList = .all
    @State private var showAdd = false
    @State private var editingTask: TaskItem?

    private var filtered: [TaskItem] {
        let cal = Calendar.current
        return store.tasks.filter { t in
            switch filter {
            case .all: return !t.isCompleted
            case .today:
                guard !t.isCompleted, let d = t.dueDate else { return false }
                return cal.isDateInToday(d) || d < Date()
            case .upcoming:
                guard !t.isCompleted, let d = t.dueDate else { return false }
                return d > Date()
            case .done: return t.isCompleted
            }
        }
        .sorted { $0.priority.rawValue > $1.priority.rawValue }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("List", selection: $filter) {
                ForEach(SmartList.allCases) { s in Text(s.rawValue).tag(s) }
            }
            .pickerStyle(.segmented)
            .padding()

            List {
                if filtered.isEmpty {
                    EmptyStateCard(systemName: "checkmark.circle", title: "All Clear", message: "No tasks in \(filter.rawValue).")
                } else {
                    ForEach(filtered) { task in
                        HStack(spacing: 12) {
                            Button {
                                Haptics.tap(.medium)
                                store.toggleTaskCompletion(task.id)
                            } label: {
                                Image(systemName: task.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.title3)
                                    .foregroundStyle(task.isCompleted ? .green : priorityColor(task.priority))
                            }
                            .buttonStyle(.plain)

                            Button {
                                editingTask = task
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(task.title)
                                        .strikethrough(task.isCompleted)
                                        .foregroundStyle(task.isCompleted ? Color.secondary : Color.primary)
                                    HStack(spacing: 8) {
                                        Text(task.priority.label).font(.caption2).foregroundStyle(priorityColor(task.priority))
                                        if let due = task.dueDate {
                                            Text(due, style: .date).font(.caption2).foregroundStyle(.secondary)
                                        }
                                        if task.recurrence != .none {
                                            Label(task.recurrence.rawValue, systemImage: "repeat").font(.caption2).foregroundStyle(.secondary)
                                        }
                                        if !task.subtasks.isEmpty {
                                            let done = task.subtasks.filter(\.isDone).count
                                            Text("\(done)/\(task.subtasks.count) subtasks").font(.caption2).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                NotificationManager.cancel(id: "task-\(task.id)")
                                store.tasks.removeAll { $0.id == task.id }
                            } label: { Label("Delete", systemImage: "trash") }
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            TaskEditorSheet(task: TaskItem(title: "")) { newTask in
                store.tasks.insert(newTask, at: 0)
                if let due = newTask.dueDate {
                    NotificationManager.requestAuthorization()
                    NotificationManager.scheduleOneTime(id: "task-\(newTask.id)", title: "Task Due", body: newTask.title, at: due)
                }
            }
        }
        .sheet(item: $editingTask) { t in
            TaskEditorSheet(task: t) { updated in
                if let idx = store.tasks.firstIndex(where: { $0.id == updated.id }) {
                    store.tasks[idx] = updated
                }
            }
        }
    }

    private func priorityColor(_ p: TaskPriority) -> Color {
        switch p {
        case .low: return .blue
        case .medium: return .orange
        case .high: return .red
        }
    }
}

private struct TaskEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var task: TaskItem
    @State private var hasDueDate: Bool
    @State private var due: Date
    @State private var newSubtask = ""
    let onSave: (TaskItem) -> Void

    init(task: TaskItem, onSave: @escaping (TaskItem) -> Void) {
        self._task = State(initialValue: task)
        self._hasDueDate = State(initialValue: task.dueDate != nil)
        self._due = State(initialValue: task.dueDate ?? Date().addingTimeInterval(3600))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Task title", text: $task.title)
                TextField("Notes", text: $task.notes)
                Picker("Priority", selection: $task.priority) {
                    ForEach(TaskPriority.allCases) { p in Text(p.label).tag(p) }
                }
                Picker("Repeat", selection: $task.recurrence) {
                    ForEach(RecurrenceRule.allCases) { r in Text(r.rawValue).tag(r) }
                }
                Toggle("Due Date & Alert", isOn: $hasDueDate)
                if hasDueDate {
                    DatePicker("Due", selection: $due)
                }
                Section("Subtasks") {
                    ForEach($task.subtasks) { $sub in
                        HStack {
                            Button { sub.isDone.toggle() } label: {
                                Image(systemName: sub.isDone ? "checkmark.square.fill" : "square")
                            }.buttonStyle(.plain)
                            TextField("Subtask", text: $sub.title)
                        }
                    }
                    HStack {
                        TextField("Add subtask…", text: $newSubtask)
                        Button("Add") {
                            guard !newSubtask.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                            task.subtasks.append(SubtaskItem(title: newSubtask))
                            newSubtask = ""
                        }
                    }
                }
            }
            .navigationTitle("Task")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        task.dueDate = hasDueDate ? due : nil
                        onSave(task)
                        dismiss()
                    }
                    .disabled(task.title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
