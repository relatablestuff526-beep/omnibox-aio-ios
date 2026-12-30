import Charts
import SwiftUI

struct CompoundInterestView: View {
    @State private var initialText = "5000"
    @State private var monthlyText = "300"
    @State private var rateText = "7.5"
    @State private var years = 20
    @State private var inflationText = "2.5"

    private var points: [GrowthPoint] {
        FinanceEngine.compoundGrowth(
            initial: Double(initialText) ?? 0,
            monthlyContribution: Double(monthlyText) ?? 0,
            annualRatePercent: Double(rateText) ?? 0,
            years: years,
            inflationPercent: Double(inflationText) ?? 0
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let last = points.last {
                    HStack(spacing: 10) {
                        MetricTile(title: "Future Value", value: String(format: "$%.0f", last.balance), subtitle: "Contributed $\(Int(last.contributed))", color: .green)
                        MetricTile(title: "Inflation-Adj.", value: String(format: "$%.0f", last.realBalance), subtitle: "\(years) yrs", color: .accentColor)
                    }
                }

                VStack(spacing: 10) {
                    inputRow("Initial Deposit ($)", $initialText)
                    inputRow("Monthly Contribution ($)", $monthlyText)
                    inputRow("Annual Return (%)", $rateText)
                    inputRow("Inflation Rate (%)", $inflationText)
                    Stepper("Horizon: \(years) years", value: $years, in: 1...50)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Growth Curve").font(.headline)
                    Chart {
                        ForEach(points) { pt in
                            LineMark(x: .value("Year", pt.id), y: .value("Value", pt.balance), series: .value("Type", "Balance"))
                                .foregroundStyle(.green)
                            LineMark(x: .value("Year", pt.id), y: .value("Value", pt.realBalance), series: .value("Type", "Inflation-Adj"))
                                .foregroundStyle(.blue)
                            LineMark(x: .value("Year", pt.id), y: .value("Value", pt.contributed), series: .value("Type", "Contributed"))
                                .foregroundStyle(.gray)
                        }
                    }
                    .frame(height: 220)
                    HStack(spacing: 14) {
                        legendDot("Balance", .green)
                        legendDot("Real (Adj)", .blue)
                        legendDot("Contributed", .gray)
                    }
                    .font(.caption2)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func inputRow(_ label: String, _ text: Binding<String>) -> some View {
        HStack {
            Text(label).font(.subheadline)
            Spacer()
            TextField("", text: text).keyboardType(.decimalPad).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).frame(width: 120)
        }
    }

    private func legendDot(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 4) { Circle().fill(color).frame(width: 8, height: 8); Text(title) }
    }
}
