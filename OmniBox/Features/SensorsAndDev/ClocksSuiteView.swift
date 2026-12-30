import SwiftUI

struct ClocksSuiteView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case world = "World", alarm = "Alarms", timer = "Timer", stopwatch = "Stopwatch", desk = "Desk"
        var id: String { rawValue }
    }

    @EnvironmentObject private var store: LifestyleStore
    @State private var mode: Mode = .world
    @State private var now = Date()
    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    // Stopwatch
    @State private var swRunning = false
    @State private var swStart: Date?
    @State private var swAccumulated: TimeInterval = 0
    @State private var swElapsed: TimeInterval = 0
    @State private var swLaps: [TimeInterval] = []
    @State private var swTimer: Timer?

    // Timer
    @State private var timerRemaining = 180
    @State private var timerRunning = false
    @State private var timerHandle: Timer?

    // Alarm modal
    @State private var showAddAlarm = false
    @State private var alarmLabel = "Alarm"
    @State private var alarmDate = Date()

    // Desk clock
    @State private var deskColor: Color = .cyan

    var body: some View {
        VStack(spacing: 12) {
            Picker("Clock Tool", selection: $mode) {
                ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            ScrollView {
                VStack(spacing: 14) {
                    switch mode {
                    case .world: worldSection
                    case .alarm: alarmSection
                    case .timer: timerSection
                    case .stopwatch: stopwatchSection
                    case .desk: deskSection
                    }
                }
                .padding()
            }
        }
        .omniBackground()
        .onReceive(ticker) { now = $0 }
        .onDisappear {
            swTimer?.invalidate()
            timerHandle?.invalidate()
        }
        .sheet(isPresented: $showAddAlarm) {
            NavigationStack {
                Form {
                    TextField("Label", text: $alarmLabel)
                    DatePicker("Time", selection: $alarmDate, displayedComponents: .hourAndMinute)
                }
                .navigationTitle("New Alarm")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAddAlarm = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            let c = Calendar.current.dateComponents([.hour, .minute], from: alarmDate)
                            let a = AlarmItem(label: alarmLabel, hour: c.hour ?? 7, minute: c.minute ?? 0, isEnabled: true)
                            store.alarms.append(a)
                            NotificationManager.requestAuthorization()
                            NotificationManager.scheduleDaily(id: "alarm-\(a.id)", title: "OmniBox Alarm", body: a.label, hour: a.hour, minute: a.minute)
                            showAddAlarm = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }

    private func formattedCityTime(_ city: WorldCity, at date: Date) -> (time: String, day: String) {
        let tz = TimeZone(identifier: city.identifier) ?? .current
        let f = DateFormatter()
        f.timeZone = tz
        f.dateFormat = "h:mm:ss a"
        let df = DateFormatter()
        df.timeZone = tz
        df.dateFormat = "EEE, MMM d"
        return (f.string(from: date), df.string(from: date))
    }

    private var worldSection: some View {
        VStack(spacing: 10) {
            ForEach(store.worldCities) { city in
                let formatted = formattedCityTime(city, at: now)
                HStack {
                    VStack(alignment: .leading) {
                        Text(city.name).font(.headline)
                        Text(formatted.day).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(formatted.time).font(.title3.weight(.bold).monospacedDigit())
                }
                .omniCard(padding: 14)
            }
        }
    }

    private var alarmSection: some View {
        VStack(spacing: 10) {
            Button { showAddAlarm = true } label: {
                Label("Add Alarm", systemImage: "plus").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent)

            ForEach($store.alarms) { $alarm in
                HStack {
                    VStack(alignment: .leading) {
                        Text(String(format: "%02d:%02d", alarm.hour, alarm.minute))
                            .font(.title.weight(.bold).monospacedDigit())
                        Text(alarm.label).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $alarm.isEnabled).labelsHidden()
                        .onChange(of: alarm.isEnabled) { _, on in
                            if on {
                                NotificationManager.requestAuthorization()
                                NotificationManager.scheduleDaily(id: "alarm-\(alarm.id)", title: "OmniBox Alarm", body: alarm.label, hour: alarm.hour, minute: alarm.minute)
                            } else {
                                NotificationManager.cancel(id: "alarm-\(alarm.id)")
                            }
                        }
                }
                .omniCard(padding: 14)
            }
        }
    }

    private var timerSection: some View {
        VStack(spacing: 16) {
            Text(HealthEngine.formatDuration(Double(timerRemaining)))
                .font(.system(size: 58, weight: .bold, design: .rounded).monospacedDigit())
                .padding(.vertical, 12)
            HStack(spacing: 12) {
                Button(timerRunning ? "Pause" : "Start") {
                    if timerRunning {
                        timerHandle?.invalidate(); timerRunning = false
                    } else {
                        timerRunning = true
                        timerHandle = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                            if timerRemaining > 0 { timerRemaining -= 1 } else {
                                timerHandle?.invalidate(); timerRunning = false
                                Haptics.success(); AudioSynthEngine.playClick()
                            }
                        }
                    }
                }.buttonStyle(.borderedProminent)
                Button("Reset") {
                    timerHandle?.invalidate(); timerRunning = false; timerRemaining = 180
                }.buttonStyle(.bordered)
            }
            HStack {
                ForEach(store.timerPresets) { preset in
                    Button(preset.label) {
                        timerHandle?.invalidate(); timerRunning = false; timerRemaining = preset.seconds
                    }.buttonStyle(.bordered)
                }
            }
        }
        .omniCard(padding: 20)
    }

    private var stopwatchSection: some View {
        VStack(spacing: 14) {
            Text(formatSW(swElapsed))
                .font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
            HStack(spacing: 12) {
                Button(swRunning ? "Stop" : "Start") {
                    if swRunning {
                        swAccumulated = swElapsed
                        swTimer?.invalidate(); swRunning = false
                    } else {
                        swStart = Date()
                        swRunning = true
                        swTimer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { _ in
                            if let s = swStart { swElapsed = swAccumulated + Date().timeIntervalSince(s) }
                        }
                    }
                }.buttonStyle(.borderedProminent)
                Button(swRunning ? "Lap" : "Reset") {
                    if swRunning {
                        swLaps.insert(swElapsed, at: 0)
                        Haptics.tap(.light)
                    } else {
                        swAccumulated = 0; swElapsed = 0; swLaps.removeAll()
                    }
                }.buttonStyle(.bordered)
            }
            if !swLaps.isEmpty {
                let best = swLaps.min() ?? 0
                VStack(spacing: 6) {
                    ForEach(Array(swLaps.enumerated()), id: \.offset) { idx, lap in
                        HStack {
                            Text("Lap \(swLaps.count - idx)").font(.caption.bold())
                            Spacer()
                            Text(formatSW(lap)).font(.subheadline.monospacedDigit())
                                .foregroundStyle(lap == best && swLaps.count > 1 ? Color.green : Color.primary)
                        }
                    }
                }
                .omniCard()
            }
        }
        .omniCard(padding: 18)
    }

    private var deskSection: some View {
        VStack(spacing: 16) {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.black)
                .frame(height: 240)
                .overlay(
                    VStack(spacing: 6) {
                        Text(now.formatted(date: .omitted, time: .shortened))
                            .font(.system(size: 62, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(deskColor)
                        Text(now.formatted(date: .complete, time: .omitted))
                            .font(.caption).foregroundStyle(deskColor.opacity(0.75))
                    }
                )
            ColorPicker("Clock Color", selection: $deskColor)
                .omniCard(padding: 12)
        }
    }

    private func formatSW(_ t: TimeInterval) -> String {
        let mins = Int(t) / 60
        let secs = Int(t) % 60
        let cs = Int((t - floor(t)) * 100)
        return String(format: "%02d:%02d.%02d", mins, secs, cs)
    }
}
