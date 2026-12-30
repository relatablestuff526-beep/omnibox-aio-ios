import Charts
import SwiftUI

struct LoanMortgageView: View {
    @State private var principalText = "350000"
    @State private var rateText = "6.5"
    @State private var yearsText = "30"
    @State private var extraText = "0"

    private var summary: LoanSummary {
        FinanceEngine.loanSummary(
            principal: Double(principalText) ?? 0,
            annualRatePercent: Double(rateText) ?? 0,
            termYears: Double(yearsText) ?? 0,
            extraMonthlyPayment: Double(extraText) ?? 0
        )
    }

    private var baseSummary: LoanSummary {
        FinanceEngine.loanSummary(
            principal: Double(principalText) ?? 0,
            annualRatePercent: Double(rateText) ?? 0,
            termYears: Double(yearsText) ?? 0,
            extraMonthlyPayment: 0
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    MetricTile(title: "Monthly Payment", value: String(format: "$%.2f", summary.monthlyPayment), color: .accentColor)
                    MetricTile(title: "Total Interest", value: String(format: "$%.0f", summary.totalInterest), color: .orange)
                }

                VStack(spacing: 10) {
                    fieldRow("Principal ($)", $principalText)
                    fieldRow("Interest Rate (%)", $rateText)
                    fieldRow("Term (Years)", $yearsText)
                    fieldRow("Extra / Month ($)", $extraText)
                    if (Double(extraText) ?? 0) > 0 {
                        let saved = max(0, baseSummary.totalInterest - summary.totalInterest)
                        let monthsSaved = max(0, baseSummary.monthsToPayoff - summary.monthsToPayoff)
                        Text(String(format: "Extra payments save $%.0f in interest (%d months earlier)!", saved, monthsSaved))
                            .font(.caption.weight(.semibold)).foregroundStyle(.green)
                    }
                }
                .omniCard()

                if !summary.schedule.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Remaining Balance Over Time").font(.headline)
                        let strideRows = summary.schedule.enumerated().compactMap { $0.offset % max(1, summary.schedule.count / 36) == 0 ? $0.element : nil }
                        Chart(strideRows) { row in
                            AreaMark(x: .value("Month", row.id), y: .value("Balance", row.balance))
                                .foregroundStyle(Color.accentColor.opacity(0.25))
                            LineMark(x: .value("Month", row.id), y: .value("Balance", row.balance))
                                .foregroundStyle(Color.accentColor)
                        }
                        .frame(height: 180)
                    }
                    .omniCard()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Sample Schedule (First 12 Months)").font(.headline)
                        ForEach(summary.schedule.prefix(12)) { row in
                            HStack {
                                Text("M\(row.id)").font(.caption.bold()).frame(width: 34, alignment: .leading)
                                Text(String(format: "Prin $%.0f", row.principal)).font(.caption.monospacedDigit()).foregroundStyle(.green)
                                Spacer()
                                Text(String(format: "Int $%.0f", row.interest)).font(.caption.monospacedDigit()).foregroundStyle(.orange)
                                Spacer()
                                Text(String(format: "$%.0f", row.balance)).font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func fieldRow(_ label: String, _ binding: Binding<String>) -> some View {
        HStack {
            Text(label).font(.subheadline)
            Spacer()
            TextField("", text: binding)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .textFieldStyle(.roundedBorder)
                .frame(width: 140)
        }
    }
}
