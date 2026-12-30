import SwiftUI

struct TipSplitterView: View {
    @State private var subtotalText = "84.50"
    @State private var taxPercent = 8.0
    @State private var tipPercent = 18.0
    @State private var people = 2
    @State private var preTaxTip = true
    @State private var roundUp = false

    private var result: TipResult {
        FinanceEngine.splitBill(
            subtotal: Double(subtotalText) ?? 0,
            taxPercent: taxPercent,
            tipPercent: tipPercent,
            people: people,
            tipOnPreTax: preTaxTip,
            roundUpTotal: roundUp
        )
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    MetricTile(title: "Per Person", value: String(format: "$%.2f", result.perPerson), subtitle: "\(people) people", color: .accentColor)
                    MetricTile(title: "Total Bill", value: String(format: "$%.2f", result.total), subtitle: String(format: "Tip $%.2f", result.tip), color: .green)
                }

                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Subtotal ($)")
                        Spacer()
                        TextField("0.00", text: $subtotalText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 140)
                    }

                    VStack(alignment: .leading) {
                        HStack { Text("Tip"); Spacer(); Text("\(Int(tipPercent))%").bold() }
                        Slider(value: $tipPercent, in: 0...40, step: 1)
                        HStack {
                            ForEach([10, 15, 18, 20, 25], id: \.self) { p in
                                Button("\(p)%") { tipPercent = Double(p) }
                                    .buttonStyle(.bordered)
                                    .tint(Int(tipPercent) == p ? .accentColor : .gray)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                    }

                    VStack(alignment: .leading) {
                        HStack { Text("Tax"); Spacer(); Text(String(format: "%.1f%%", taxPercent)).bold() }
                        Slider(value: $taxPercent, in: 0...20, step: 0.5)
                    }

                    Stepper("Split between: \(people) \(people == 1 ? "person" : "people")", value: $people, in: 1...30)
                    Toggle("Calculate tip on pre-tax subtotal", isOn: $preTaxTip)
                    Toggle("Round total up to whole dollar", isOn: $roundUp)
                }
                .omniCard()

                VStack(spacing: 8) {
                    row("Subtotal", result.subtotal)
                    row("Tax", result.tax)
                    row("Tip", result.tip)
                    Divider()
                    row("Total", result.total, bold: true)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func row(_ label: String, _ amount: Double, bold: Bool = false) -> some View {
        HStack {
            Text(label).font(bold ? .headline : .subheadline)
            Spacer()
            Text(String(format: "$%.2f", amount)).font((bold ? Font.headline : Font.subheadline).monospacedDigit())
        }
    }
}
