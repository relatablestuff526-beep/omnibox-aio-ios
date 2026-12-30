import SwiftUI

struct CountdownsView: View {
    @EnvironmentObject private var store: ProductivityStore
    @State private var showAdd = false
    @State private var title = ""
    @State private var target = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(store.countdowns.sorted { $0.targetDate < $1.targetDate }) { event in
                    let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: event.targetDate)).day ?? 0
                    HStack {
                        IconBadge(systemName: event.symbol, colors: [.orange, .pink], size: 44)
                        VStack(alignment: .leading) {
                            Text(event.title).font(.headline)
                            Text(event.targetDate, style: .date).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("\(abs(days))")
                                .font(.title.weight(.bold).monospacedDigit())
                                .foregroundStyle(days >= 0 ? Color.accentColor : Color.secondary)
                            Text(days == 0 ? "Today!" : (days > 0 ? "days left" : "days ago"))
                                .font(.caption2).foregroundStyle(.secondary)
                        }
                        ShareLink(item: "\(event.title): \(abs(days)) \(days >= 0 ? "days left" : "days ago") (\(event.targetDate.formatted(date: .abbreviated, time: .omitted)))") {
                            Image(systemName: "square.and.arrow.up").font(.caption).padding(.leading, 6)
                        }
                    }
                    .omniCard()
                    .contextMenu {
                        Button(role: .destructive) {
                            store.countdowns.removeAll { $0.id == event.id }
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
                if store.countdowns.isEmpty {
                    EmptyStateCard(systemName: "calendar.badge.clock", title: "No Countdowns", message: "Tap + to track birthdays, trips, or milestones.")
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
                    TextField("Event title", text: $title)
                    DatePicker("Target date", selection: $target, displayedComponents: .date)
                }
                .navigationTitle("New Countdown")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Add") {
                            store.countdowns.append(CountdownEvent(title: title, targetDate: target))
                            title = ""; showAdd = false
                        }
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
