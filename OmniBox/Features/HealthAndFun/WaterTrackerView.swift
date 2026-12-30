import Charts
import SwiftUI

struct WaterTrackerView: View {
    @EnvironmentObject private var store: LifestyleStore
    @State private var reminderOn = false

    private var progress: Double {
        guard store.waterGoalMl > 0 else { return 0 }
        return min(1.0, Double(store.todayWaterMl) / Double(store.waterGoalMl))
    }

    private var last7Days: [(label: String, ml: Int)] {
        let cal = Calendar.current
        let df = DateFormatter(); df.dateFormat = "E"
        return (0..<7).reversed().compactMap { offset -> (String, Int)? in
            guard let d = cal.date(byAdding: .day, value: -offset, to: Date()) else { return nil }
            let key = HabitItem.dayKey(d)
            return (df.string(from: d), store.waterLog[key] ?? 0)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ZStack {
                    Circle().stroke(Color.cyan.opacity(0.2), lineWidth: 18)
                    Circle()
                        .trim(from: 0, to: max(0.001, progress))
                        .stroke(Color.cyan.gradient, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.35), value: progress)
                    VStack(spacing: 4) {
                        Image(systemName: "drop.fill").font(.title).foregroundStyle(.cyan)
                        Text("\(store.todayWaterMl) mL").font(.title.bold().monospacedDigit())
                        Text("of \(store.waterGoalMl) mL (\(Int(progress * 100))%)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 220, height: 220)
                .padding(.vertical, 6)

                HStack(spacing: 10) {
                    ForEach([150, 250, 500, 750], id: \.self) { amt in
                        Button("+\(amt)mL") {
                            store.addWater(amt); Haptics.success()
                        }
                        .buttonStyle(.borderedProminent).tint(.cyan)
                        .frame(maxWidth: .infinity)
                    }
                }

                HStack {
                    Button("-250 mL") { store.addWater(-250); Haptics.tap(.light) }.buttonStyle(.bordered)
                    Spacer()
                    Stepper("Goal: \(store.waterGoalMl) mL", value: $store.waterGoalMl, in: 500...6000, step: 250)
                        .labelsHidden()
                    Text("Goal: \(store.waterGoalMl) mL").font(.caption.bold())
                }
                .omniCard(padding: 12)

                VStack(alignment: .leading, spacing: 8) {
                    Text("7-Day Hydration History").font(.headline)
                    Chart(last7Days, id: \.label) { item in
                        BarMark(x: .value("Day", item.label), y: .value("mL", item.ml))
                            .foregroundStyle(Color.cyan.gradient)
                            .cornerRadius(6)
                        RuleMark(y: .value("Goal", store.waterGoalMl))
                            .foregroundStyle(.secondary)
                            .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    }
                    .frame(height: 160)
                }
                .omniCard()

                Toggle("Daily hydration reminder (10 AM)", isOn: $reminderOn)
                    .onChange(of: reminderOn) { _, on in
                        if on {
                            NotificationManager.requestAuthorization()
                            NotificationManager.scheduleDaily(id: "water-daily", title: "Hydration Check", body: "Time to drink a glass of water!", hour: 10, minute: 0)
                        } else {
                            NotificationManager.cancel(id: "water-daily")
                        }
                    }
                    .omniCard(padding: 12)
            }
            .padding()
        }
        .omniBackground()
    }
}
