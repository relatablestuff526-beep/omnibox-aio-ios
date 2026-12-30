import Foundation

enum ActivityLevel: String, CaseIterable, Identifiable {
    case sedentary = "Sedentary"
    case light = "Light (1–3 days/wk)"
    case moderate = "Moderate (3–5 days/wk)"
    case active = "Active (6–7 days/wk)"
    case athlete = "Very Active"

    var id: String { rawValue }
    var multiplier: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .athlete: return 1.9
        }
    }
}

enum BiologicalSex: String, CaseIterable, Identifiable {
    case male = "Male"
    case female = "Female"
    var id: String { rawValue }
}

enum HealthEngine {
    static func bmi(weightKg: Double, heightCm: Double) -> Double {
        guard heightCm > 0, weightKg > 0 else { return 0 }
        let m = heightCm / 100.0
        return weightKg / (m * m)
    }

    static func bmiCategory(_ bmi: Double) -> String {
        switch bmi {
        case ..<18.5: return "Underweight"
        case 18.5..<25: return "Normal"
        case 25..<30: return "Overweight"
        default: return "Obese"
        }
    }

    /// Mifflin-St Jeor equation
    static func bmr(weightKg: Double, heightCm: Double, ageYears: Int, sex: BiologicalSex) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(ageYears)
        return sex == .male ? base + 5 : base - 161
    }

    static func tdee(weightKg: Double, heightCm: Double, ageYears: Int, sex: BiologicalSex, activity: ActivityLevel) -> Double {
        bmr(weightKg: weightKg, heightCm: heightCm, ageYears: ageYears, sex: sex) * activity.multiplier
    }

    static func macros(calories: Double, proteinPct: Double = 0.30, carbPct: Double = 0.40, fatPct: Double = 0.30) -> (proteinG: Int, carbsG: Int, fatG: Int) {
        let p = Int((calories * proteinPct / 4.0).rounded())
        let c = Int((calories * carbPct / 4.0).rounded())
        let f = Int((calories * fatPct / 9.0).rounded())
        return (p, c, f)
    }

    static func oneRepMaxEpley(weight: Double, reps: Int) -> Double {
        guard weight > 0, reps > 0 else { return 0 }
        if reps == 1 { return weight }
        return weight * (1.0 + Double(reps) / 30.0)
    }

    static func paceSecondsPerUnit(distance: Double, totalSeconds: Double) -> Double {
        guard distance > 0, totalSeconds > 0 else { return 0 }
        return totalSeconds / distance
    }

    static func formatDuration(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded()))
        let h = s / 3600
        let m = (s % 3600) / 60
        let rem = s % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, rem) }
        return String(format: "%d:%02d", m, rem)
    }

    /// Optimal 90-minute sleep cycles assuming ~15 min to fall asleep.
    static func wakeUpTimes(from bedTime: Date, cycles: [Int] = [4, 5, 6]) -> [(cycles: Int, date: Date, hours: Double)] {
        cycles.map { c in
            let minutes = 15 + c * 90
            let date = Calendar.current.date(byAdding: .minute, value: minutes, to: bedTime) ?? bedTime
            return (c, date, Double(c) * 1.5)
        }
    }

    enum BreathingPattern: String, CaseIterable, Identifiable {
        case box = "Box (4-4-4-4)"
        case relax478 = "4-7-8 Relax"
        case coherent = "Coherent (5-5)"

        var id: String { rawValue }
        var phases: [(label: String, seconds: Int)] {
            switch self {
            case .box: return [("Inhale", 4), ("Hold", 4), ("Exhale", 4), ("Hold", 4)]
            case .relax478: return [("Inhale", 4), ("Hold", 7), ("Exhale", 8)]
            case .coherent: return [("Inhale", 5), ("Exhale", 5)]
            }
        }
    }
}
