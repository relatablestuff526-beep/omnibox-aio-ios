import SwiftUI

struct DateTimeCalcView: View {
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
    @State private var birthDate = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
    @State private var addBusiness = 10
    @State private var epochInput = String(Int(Date().timeIntervalSince1970))
    @State private var baseHour = 14

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Date Difference & Business Days").font(.headline)
                    DatePicker("Start", selection: $startDate, displayedComponents: .date)
                    DatePicker("End", selection: $endDate, displayedComponents: .date)
                    let calDays = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: startDate), to: Calendar.current.startOfDay(for: endDate)).day ?? 0
                    let biz = ConvertersEngine.businessDays(between: startDate, and: endDate)
                    HStack {
                        MetricTile(title: "Calendar Days", value: "\(calDays)", color: .accentColor)
                        MetricTile(title: "Business Days", value: "\(biz)", color: .green)
                    }
                    Stepper("Add \(addBusiness) business days to Start", value: $addBusiness, in: -250...250)
                    Text("Result: \(ConvertersEngine.addBusinessDays(addBusiness, to: startDate).formatted(date: .complete, time: .omitted))")
                        .font(.caption.weight(.semibold)).foregroundStyle(Color.accentColor)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Age Calculator").font(.headline)
                    DatePicker("Birthday", selection: $birthDate, in: ...Date(), displayedComponents: .date)
                    let age = ConvertersEngine.ageComponents(from: birthDate)
                    Text("\(age.year ?? 0) years, \(age.month ?? 0) months, \(age.day ?? 0) days")
                        .font(.title3.weight(.bold)).foregroundStyle(Color.accentColor)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Unix Epoch Converter").font(.headline)
                    HStack {
                        TextField("Epoch seconds", text: $epochInput)
                            .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                        Button("Now") { epochInput = String(Int(Date().timeIntervalSince1970)) }.buttonStyle(.bordered)
                    }
                    if let sec = Double(epochInput) {
                        let d = Date(timeIntervalSince1970: sec)
                        Text("UTC: \(d.formatted(.iso8601))").font(.caption.monospaced())
                        Text("Local: \(d.formatted(date: .long, time: .standard))").font(.caption)
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Timezone Overlap Helper").font(.headline)
                    Stepper("Base Hour (UTC): \(String(format: "%02d:00", baseHour))", value: $baseHour, in: 0...23)
                    ForEach([
                        ("San Francisco", "America/Los_Angeles"),
                        ("New York", "America/New_York"),
                        ("London", "Europe/London"),
                        ("Berlin", "Europe/Berlin"),
                        ("Tokyo", "Asia/Tokyo"),
                        ("Sydney", "Australia/Sydney")
                    ], id: \.1) { name, tzid in
                        if let tz = TimeZone(identifier: tzid) {
                            let offset = tz.secondsFromGMT() / 3600
                            let localHr = (baseHour + offset + 48) % 24
                            let working = (9...17).contains(localHr)
                            HStack {
                                Text(name).font(.subheadline)
                                Spacer()
                                Text(String(format: "%02d:00", localHr)).font(.subheadline.monospacedDigit().bold())
                                Circle().fill(working ? Color.green : Color.secondary.opacity(0.35)).frame(width: 8, height: 8)
                            }
                        }
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
