import Charts
import SwiftUI
import UniformTypeIdentifiers

struct ExpenseTrackerView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var showAdd = false
    @State private var showExporter = false
    @State private var filterKind: TransactionKind? = nil

    private var monthIncome: Double { store.totalForMonth(.income) }
    private var monthExpense: Double { store.totalForMonth(.expense) }
    private var net: Double { monthIncome - monthExpense }

    private var visible: [FinanceTransaction] {
        store.transactions
            .filter { filterKind == nil || $0.kind == filterKind }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    MetricTile(title: "Income", value: String(format: "$%.0f", monthIncome), color: .green)
                    MetricTile(title: "Expenses", value: String(format: "$%.0f", monthExpense), color: .red)
                    MetricTile(title: "Net", value: String(format: "$%.0f", net), color: net >= 0 ? .accentColor : .red)
                }

                let byCat = store.spentByCategory()
                if !byCat.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("This Month by Category").font(.headline)
                        Chart(byCat, id: \.category) { item in
                            SectorMark(
                                angle: .value("Amount", item.total),
                                innerRadius: .ratio(0.55),
                                angularInset: 2
                            )
                            .foregroundStyle(by: .value("Category", item.category))
                        }
                        .frame(height: 190)
                    }
                    .omniCard()
                }

                Picker("Filter", selection: $filterKind) {
                    Text("All").tag(TransactionKind?.none)
                    Text("Expenses").tag(TransactionKind?.some(.expense))
                    Text("Income").tag(TransactionKind?.some(.income))
                }
                .pickerStyle(.segmented)

                VStack(spacing: 10) {
                    ForEach(visible) { tx in
                        HStack {
                            IconBadge(
                                systemName: tx.kind == .income ? "arrow.down.left" : "arrow.up.right",
                                color: tx.kind == .income ? .green : .red,
                                size: 36
                            )
                            VStack(alignment: .leading) {
                                Text(tx.title).font(.headline)
                                Text("\(tx.category) • \(tx.date.formatted(date: .abbreviated, time: .omitted))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(String(format: "%@$%.2f", tx.kind == .income ? "+" : "-", tx.amount))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(tx.kind == .income ? Color.green : Color.primary)
                            Button(role: .destructive) {
                                store.transactions.removeAll { $0.id == tx.id }
                            } label: {
                                Image(systemName: "trash").font(.caption).foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .omniCard(padding: 12)
                    }
                }
            }
            .padding()
        }
        .omniBackground()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showExporter = true } label: { Image(systemName: "square.and.arrow.up") }
            }
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .fileExporter(
            isPresented: $showExporter,
            document: ExportableFileDocument(text: store.transactionsCSV()),
            contentType: .commaSeparatedText,
            defaultFilename: "OmniBox-Transactions.csv"
        ) { _ in }
        .sheet(isPresented: $showAdd) {
            AddTransactionSheet { store.transactions.insert($0, at: 0) }
        }
    }
}

private struct AddTransactionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var amountText = ""
    @State private var kind: TransactionKind = .expense
    @State private var category = "Food"
    @State private var date = Date()
    @State private var note = ""
    let onAdd: (FinanceTransaction) -> Void

    private var categories: [String] {
        kind == .expense ? FinanceStore.expenseCategories : FinanceStore.incomeCategories
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Type", selection: $kind) {
                    ForEach(TransactionKind.allCases) { k in Text(k.rawValue).tag(k) }
                }
                .pickerStyle(.segmented)
                .onChange(of: kind) { _, _ in category = categories.first ?? "Other" }
                TextField("Title", text: $title)
                TextField("Amount", text: $amountText).keyboardType(.decimalPad)
                Picker("Category", selection: $category) {
                    ForEach(categories, id: \.self) { Text($0).tag($0) }
                }
                DatePicker("Date", selection: $date, displayedComponents: .date)
                TextField("Note (optional)", text: $note)
            }
            .navigationTitle("Add Entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let tx = FinanceTransaction(title: title, amount: Double(amountText) ?? 0, kind: kind, category: category, date: date, note: note)
                        onAdd(tx)
                        dismiss()
                    }
                    .disabled(title.isEmpty || (Double(amountText) ?? 0) <= 0)
                }
            }
        }
    }
}
