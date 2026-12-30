import SwiftUI

struct CurrencyConverterView: View {
    @State private var amountText = "100"
    @State private var fromCode = "USD"
    @State private var toCode = "EUR"
    @State private var rates: [String: Double] = ConvertersEngine.fallbackUSDRates
    @State private var statusText = "Offline fallback rates"
    @State private var isLoading = false

    private var codes: [String] { rates.keys.sorted() }
    private var amount: Double { Double(amountText) ?? 0 }
    private var converted: Double {
        ConvertersEngine.convertCurrency(amount: amount, from: fromCode, to: toCode, ratesUSD: rates)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 12) {
                    HStack {
                        TextField("Amount", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title2.weight(.bold).monospacedDigit())
                            .textFieldStyle(.roundedBorder)
                        Picker("From", selection: $fromCode) {
                            ForEach(codes, id: \.self) { Text($0).tag($0) }
                        }
                    }

                    Button {
                        let tmp = fromCode
                        fromCode = toCode
                        toCode = tmp
                        Haptics.tap(.light)
                    } label: {
                        Label("Swap", systemImage: "arrow.up.arrow.down")
                    }
                    .buttonStyle(.bordered)

                    HStack {
                        Text(String(format: "%.2f %@", converted, toCode))
                            .font(.title.weight(.bold).monospacedDigit())
                            .foregroundStyle(Color.accentColor)
                        Spacer()
                        Picker("To", selection: $toCode) {
                            ForEach(codes, id: \.self) { Text($0).tag($0) }
                        }
                    }

                    HStack {
                        Text(statusText).font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            Task { await fetchLiveRates() }
                        } label: {
                            if isLoading { ProgressView().controlSize(.small) } else { Label("Refresh", systemImage: "arrow.clockwise").font(.caption) }
                        }
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Compare Against Popular Currencies").font(.headline)
                    ForEach(["USD", "EUR", "GBP", "JPY", "CAD", "AUD", "CHF", "CNY", "INR", "MXN"].filter { rates[$0] != nil }, id: \.self) { code in
                        let v = ConvertersEngine.convertCurrency(amount: amount, from: fromCode, to: code, ratesUSD: rates)
                        HStack {
                            Text(code).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(String(format: "%.2f", v)).font(.subheadline.monospacedDigit())
                        }
                        Divider()
                    }
                }
                .omniCard()
            }
            .padding()
        }
        .omniBackground()
    }

    private func fetchLiveRates() async {
        isLoading = true
        defer { isLoading = false }
        guard let url = URL(string: "https://api.frankfurter.app/latest?from=USD") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            struct Resp: Decodable { let date: String; let rates: [String: Double] }
            let decoded = try JSONDecoder().decode(Resp.self, from: data)
            var merged = decoded.rates
            merged["USD"] = 1.0
            rates = merged
            statusText = "Live rates (\(decoded.date))"
            Haptics.success()
        } catch {
            statusText = "Offline — using cached rates"
        }
    }
}
