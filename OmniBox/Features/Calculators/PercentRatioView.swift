import SwiftUI

struct PercentRatioView: View {
    @State private var origVal = "100"
    @State private var newVal = "125"
    @State private var priceText = "80"
    @State private var discountPct = "25"
    @State private var costText = "40"
    @State private var sellText = "65"
    @State private var widthText = "1920"
    @State private var heightText = "1080"

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Percent Change").font(.headline)
                    HStack {
                        TextField("From", text: $origVal).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                        TextField("To", text: $newVal).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                    }
                    let ch = ConvertersEngine.percentChange(from: Double(origVal) ?? 0, to: Double(newVal) ?? 0)
                    Text(String(format: "%+.2f%%", ch)).font(.title2.weight(.bold)).foregroundStyle(ch >= 0 ? .green : .red)
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Discount Calculator").font(.headline)
                    HStack {
                        TextField("Price", text: $priceText).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                        TextField("Off %", text: $discountPct).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                    }
                    let price = Double(priceText) ?? 0
                    let off = price * (Double(discountPct) ?? 0) / 100
                    HStack {
                        Text(String(format: "Final: $%.2f", price - off)).font(.headline).foregroundStyle(.green)
                        Spacer()
                        Text(String(format: "Save: $%.2f", off)).font(.subheadline).foregroundStyle(.secondary)
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Markup & Margin").font(.headline)
                    HStack {
                        TextField("Cost", text: $costText).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                        TextField("Sell", text: $sellText).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                    }
                    let cost = Double(costText) ?? 0
                    let sell = Double(sellText) ?? 0
                    let profit = sell - cost
                    let markup = cost > 0 ? (profit / cost) * 100 : 0
                    let margin = sell > 0 ? (profit / sell) * 100 : 0
                    Text(String(format: "Profit $%.2f • Markup %.1f%% • Margin %.1f%%", profit, markup, margin))
                        .font(.subheadline.weight(.semibold))
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Aspect Ratio Simplifier").font(.headline)
                    HStack {
                        TextField("Width", text: $widthText).textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                        Text("×")
                        TextField("Height", text: $heightText).textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                    }
                    let w = Int(widthText) ?? 0
                    let h = Int(heightText) ?? 0
                    Text("Ratio: \(ConvertersEngine.aspectRatioSimplified(width: w, height: h))")
                        .font(.title3.weight(.bold)).foregroundStyle(Color.accentColor)
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }
}
