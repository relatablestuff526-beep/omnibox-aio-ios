import SwiftUI

struct HealthCalculatorsView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case body = "BMI & TDEE", liftPace = "1RM & Pace", sleep = "Sleep", breath = "Breathing"
        var id: String { rawValue }
    }

    @State private var tab: Tab = .body
    @State private var weightKg = "72"
    @State private var heightCm = "175"
    @State private var age = 28
    @State private var sex: BiologicalSex = .male
    @State private var activity: ActivityLevel = .moderate

    @State private var liftWeight = "100"
    @State private var liftReps = 5
    @State private var runDistance = "5"
    @State private var runMinutes = "25"

    @State private var bedTime = Date()

    @State private var pattern: HealthEngine.BreathingPattern = .box
    @State private var breathing = false
    @State private var phaseIdx = 0
    @State private var phaseSecLeft = 4
    @State private var breathTimer: Timer?

    var body: some View {
        VStack(spacing: 10) {
            Picker("Health Tool", selection: $tab) {
                ForEach(Tab.allCases) { t in Text(t.rawValue).tag(t) }
            }.pickerStyle(.segmented).padding(.horizontal)

            ScrollView {
                VStack(spacing: 16) {
                    switch tab {
                    case .body: bodySection
                    case .liftPace: liftPaceSection
                    case .sleep: sleepSection
                    case .breath: breathSection
                    }
                }.padding()
            }
        }
        .omniBackground()
        .onDisappear { stopBreath() }
    }

    private var bodySection: some View {
        let w = Double(weightKg) ?? 72
        let h = Double(heightCm) ?? 175
        let bmiVal = HealthEngine.bmi(weightKg: w, heightCm: h)
        let bmrVal = HealthEngine.bmr(weightKg: w, heightCm: h, ageYears: age, sex: sex)
        let tdeeVal = HealthEngine.tdee(weightKg: w, heightCm: h, ageYears: age, sex: sex, activity: activity)
        let mac = HealthEngine.macros(calories: tdeeVal)
        return VStack(spacing: 14) {
            VStack(spacing: 10) {
                HStack { Text("Weight (kg)"); Spacer(); TextField("", text: $weightKg).keyboardType(.decimalPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).frame(width: 90) }
                HStack { Text("Height (cm)"); Spacer(); TextField("", text: $heightCm).keyboardType(.decimalPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).frame(width: 90) }
                Stepper("Age: \(age)", value: $age, in: 10...100)
                Picker("Sex", selection: $sex) { ForEach(BiologicalSex.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
                Picker("Activity", selection: $activity) { ForEach(ActivityLevel.allCases) { Text($0.rawValue).tag($0) } }
            }.omniCard()

            HStack(spacing: 10) {
                MetricTile(title: "BMI", value: String(format: "%.1f", bmiVal), subtitle: HealthEngine.bmiCategory(bmiVal), color: .green)
                MetricTile(title: "BMR", value: "\(Int(bmrVal))", subtitle: "kcal/day rest", color: .blue)
                MetricTile(title: "TDEE", value: "\(Int(tdeeVal))", subtitle: "kcal/day maint", color: .orange)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("Balanced Macro Split (30/40/30)").font(.headline)
                Text("Protein: \(mac.proteinG)g • Carbs: \(mac.carbsG)g • Fat: \(mac.fatG)g")
                    .font(.subheadline.weight(.semibold))
            }.omniCard()
        }
    }

    private var liftPaceSection: some View {
        let oneRM = HealthEngine.oneRepMaxEpley(weight: Double(liftWeight) ?? 0, reps: liftReps)
        let paceSec = HealthEngine.paceSecondsPerUnit(distance: Double(runDistance) ?? 0, totalSeconds: (Double(runMinutes) ?? 0) * 60)
        return VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("1RM Strength Estimator (Epley)").font(.headline)
                HStack {
                    TextField("Weight", text: $liftWeight).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    Stepper("Reps: \(liftReps)", value: $liftReps, in: 1...20)
                }
                Text(String(format: "Estimated 1RM: %.1f", oneRM)).font(.title3.bold()).foregroundStyle(Color.accentColor)
            }.omniCard()

            VStack(alignment: .leading, spacing: 10) {
                Text("Running Pace Calculator").font(.headline)
                HStack {
                    TextField("Distance (km/mi)", text: $runDistance).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                    TextField("Total min", text: $runMinutes).keyboardType(.decimalPad).textFieldStyle(.roundedBorder)
                }
                Text("Pace: \(HealthEngine.formatDuration(paceSec)) per unit").font(.title3.bold()).foregroundStyle(.green)
            }.omniCard()
        }
    }

    private var sleepSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("90-Minute Sleep Cycle Planner").font(.headline)
            DatePicker("Bedtime", selection: $bedTime, displayedComponents: .hourAndMinute)
            ForEach(HealthEngine.wakeUpTimes(from: bedTime, cycles: [3, 4, 5, 6]), id: \.cycles) { item in
                HStack {
                    Text("\(item.cycles) cycles (\(String(format: "%.1f", item.hours)) hrs)").font(.subheadline)
                    Spacer()
                    Text(item.date.formatted(date: .omitted, time: .shortened)).font(.headline.monospacedDigit()).foregroundStyle(item.cycles >= 5 ? .green : .orange)
                }
                Divider()
            }
            Text("Assumes ~15 minutes to fall asleep.").font(.caption).foregroundStyle(.secondary)
        }.omniCard()
    }

    private var breathSection: some View {
        let currentPhase = pattern.phases[phaseIdx % pattern.phases.count]
        return VStack(spacing: 18) {
            Picker("Pattern", selection: $pattern) {
                ForEach(HealthEngine.BreathingPattern.allCases) { p in Text(p.rawValue).tag(p) }
            }.pickerStyle(.segmented)
            .onChange(of: pattern) { _, _ in stopBreath() }

            ZStack {
                Circle()
                    .fill(Color.teal.opacity(0.22))
                    .frame(width: currentPhase.label == "Inhale" && breathing ? 220 : (currentPhase.label == "Exhale" && breathing ? 120 : 170),
                           height: currentPhase.label == "Inhale" && breathing ? 220 : (currentPhase.label == "Exhale" && breathing ? 120 : 170))
                    .animation(.easeInOut(duration: Double(currentPhase.seconds)), value: phaseIdx)
                VStack {
                    Text(breathing ? currentPhase.label : "Ready").font(.title2.bold())
                    if breathing { Text("\(phaseSecLeft)s").font(.largeTitle.monospacedDigit()) }
                }
            }
            .frame(height: 240)

            Button(breathing ? "Stop" : "Start Breathing Pacer") {
                breathing ? stopBreath() : startBreath()
            }.buttonStyle(.borderedProminent).tint(.teal)
        }.omniCard(padding: 20)
    }

    private func startBreath() {
        breathing = true
        phaseIdx = 0
        phaseSecLeft = pattern.phases[0].seconds
        breathTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if phaseSecLeft > 1 {
                phaseSecLeft -= 1
            } else {
                phaseIdx = (phaseIdx + 1) % pattern.phases.count
                phaseSecLeft = pattern.phases[phaseIdx].seconds
                Haptics.tap(.soft)
            }
        }
    }

    private func stopBreath() {
        breathTimer?.invalidate(); breathTimer = nil
        breathing = false; phaseIdx = 0
    }
}
