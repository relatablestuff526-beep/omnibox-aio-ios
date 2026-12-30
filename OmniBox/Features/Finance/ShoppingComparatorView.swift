import SwiftUI

struct ShoppingComparatorView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var itemName = ""
    @State private var itemAisle = "Produce"
    @State private var itemPrice = ""

    @State private var priceA = "4.99"
    @State private var qtyA = "16"
    @State private var priceB = "7.49"
    @State private var qtyB = "28"

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Unit-Price Better Deal Checker").font(.headline)
                    HStack {
                        VStack {
                            Text("Option A").font(.caption.bold())
                            TextField("Price", text: $priceA).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                            TextField("Qty/oz/g", text: $qtyA).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                            let upA = FinanceEngine.unitPrice(price: Double(priceA) ?? 0, quantity: Double(qtyA) ?? 0)
                            Text(String(format: "$%.4f / unit", upA)).font(.caption.monospacedDigit())
                        }
                        VStack {
                            Text("Option B").font(.caption.bold())
                            TextField("Price", text: $priceB).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                            TextField("Qty/oz/g", text: $qtyB).textFieldStyle(.roundedBorder).keyboardType(.decimalPad)
                            let upB = FinanceEngine.unitPrice(price: Double(priceB) ?? 0, quantity: Double(qtyB) ?? 0)
                            Text(String(format: "$%.4f / unit", upB)).font(.caption.monospacedDigit())
                        }
                    }
                    let uA = FinanceEngine.unitPrice(price: Double(priceA) ?? 0, quantity: Double(qtyA) ?? 0)
                    let uB = FinanceEngine.unitPrice(price: Double(priceB) ?? 0, quantity: Double(qtyB) ?? 0)
                    if uA > 0 && uB > 0 {
                        let winner = uA < uB ? "Option A is cheaper" : (uB < uA ? "Option B is cheaper" : "Exact tie")
                        let pct = abs(uA - uB) / max(uA, uB) * 100
                        Text("\(winner) (saves \(String(format: "%.1f%%", pct)) per unit)")
                            .font(.subheadline.weight(.bold)).foregroundStyle(.green)
                    }
                }
                .omniCard()

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Shopping List").font(.headline)
                        Spacer()
                        Text(String(format: "Total: $%.2f", store.shoppingTotal)).font(.subheadline.bold().monospacedDigit()).foregroundStyle(Color.accentColor)
                    }
                    HStack {
                        TextField("Item", text: $itemName).textFieldStyle(.roundedBorder)
                        TextField("$", text: $itemPrice).textFieldStyle(.roundedBorder).keyboardType(.decimalPad).frame(width: 72)
                        Button("Add") {
                            guard !itemName.isEmpty else { return }
                            store.shoppingList.append(ShoppingItem(name: itemName, aisle: itemAisle, price: Double(itemPrice) ?? 0))
                            itemName = ""; itemPrice = ""
                        }.buttonStyle(.borderedProminent)
                    }
                    ForEach($store.shoppingList) { $item in
                        HStack {
                            Button { item.isChecked.toggle() } label: {
                                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(item.isChecked ? Color.green : Color.secondary)
                            }.buttonStyle(.plain)
                            Text(item.name).strikethrough(item.isChecked)
                            Spacer()
                            Stepper("x\(item.quantity)", value: $item.quantity, in: 1...99).labelsHidden()
                            Text("x\(item.quantity)").font(.caption.monospacedDigit())
                            Text(String(format: "$%.2f", item.price * Double(item.quantity))).font(.caption.monospacedDigit())
                            Button(role: .destructive) {
                                store.shoppingList.removeAll { $0.id == item.id }
                            } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.buttonStyle(.plain)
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
