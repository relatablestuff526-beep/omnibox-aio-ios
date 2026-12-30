import Charts
import SwiftUI

struct JournalView: View {
    @EnvironmentObject private var store: ProductivityStore
    @State private var mood = 4
    @State private var text = ""
    @State private var gratitude = ""
    @State private var promptIndex = 0

    private let prompts = [
        "What energized you most today?",
        "One small win worth celebrating?",
        "What's on your mind right now?",
        "What would make tomorrow 10% better?"
    ]
    private let emojis = ["😞", "😕", "😐", "🙂", "😄"]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Daily Check-In").font(.headline)
                        Spacer()
                        Button("New Prompt") { promptIndex = (promptIndex + 1) % prompts.count }.font(.caption)
                    }
                    Text(prompts[promptIndex]).font(.subheadline).foregroundStyle(.secondary)
                    HStack {
                        ForEach(1...5, id: \.self) { m in
                            Button {
                                mood = m; Haptics.select()
                            } label: {
                                Text(emojis[m - 1])
                                    .font(.title)
                                    .padding(8)
                                    .background(mood == m ? Color.accentColor.opacity(0.2) : Color.clear, in: Circle())
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    TextEditor(text: $text)
                        .frame(minHeight: 100)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.2)))
                    TextField("One thing you're grateful for…", text: $gratitude)
                        .textFieldStyle(.roundedBorder)
                    Button {
                        let entry = JournalEntry(mood: mood, prompt: prompts[promptIndex], text: text, gratitude: gratitude)
                        store.journal.insert(entry, at: 0)
                        text = ""; gratitude = ""
                        Haptics.success()
                    } label: {
                        Text("Save Entry").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty && gratitude.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .omniCard()

                if store.journal.count >= 2 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Mood Trend").font(.headline)
                        Chart(Array(store.journal.prefix(14).reversed().enumerated()), id: \.offset) { idx, e in
                            LineMark(x: .value("Entry", idx), y: .value("Mood", e.mood))
                                .foregroundStyle(Color.purple)
                            PointMark(x: .value("Entry", idx), y: .value("Mood", e.mood))
                                .foregroundStyle(Color.purple)
                        }
                        .chartYScale(domain: 1...5)
                        .frame(height: 120)
                    }
                    .omniCard()
                }

                ForEach(store.journal) { entry in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(emojis[max(0, min(4, entry.mood - 1))])
                            Text(entry.date, style: .date).font(.caption.weight(.semibold))
                            Spacer()
                            Button(role: .destructive) {
                                store.journal.removeAll { $0.id == entry.id }
                            } label: { Image(systemName: "trash").font(.caption).foregroundStyle(.secondary) }
                        }
                        if !entry.text.isEmpty { Text(entry.text).font(.subheadline) }
                        if !entry.gratitude.isEmpty {
                            Text("Grateful for: \(entry.gratitude)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
    }
}
