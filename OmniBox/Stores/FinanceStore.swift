import Foundation

enum TransactionKind: String, CaseIterable, Codable, Identifiable {
    case expense = "Expense"
    case income = "Income"
    var id: String { rawValue }
}

struct FinanceTransaction: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var amount: Double
    var kind: TransactionKind
    var category: String
    var date: Date = Date()
    var note: String = ""
}

enum BillingCycle: String, CaseIterable, Codable, Identifiable {
    case weekly = "Weekly"
    case monthly = "Monthly"
    case yearly = "Yearly"
    var id: String { rawValue }

    var annualMultiplier: Double {
        switch self {
        case .weekly: return 52
        case .monthly: return 12
        case .yearly: return 1
        }
    }
}

struct SubscriptionItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var price: Double
    var cycle: BillingCycle = .monthly
    var nextRenewal: Date = Date()
    var notifyBefore: Bool = true
}

struct ShoppingItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var aisle: String = "General"
    var price: Double = 0
    var quantity: Int = 1
    var isChecked: Bool = false
}

@MainActor
final class FinanceStore: ObservableObject {
    @Published var transactions: [FinanceTransaction] = [] { didSet { persist() } }
    @Published var monthlyBudgets: [String: Double] = ["Food": 500, "Transport": 200, "Entertainment": 150, "Utilities": 250] { didSet { persist() } }
    @Published var subscriptions: [SubscriptionItem] = [] { didSet { persist() } }
    @Published var shoppingList: [ShoppingItem] = [] { didSet { persist() } }

    static let expenseCategories = ["Food", "Transport", "Housing", "Utilities", "Shopping", "Health", "Entertainment", "Travel", "Other"]
    static let incomeCategories = ["Salary", "Freelance", "Gift", "Refund", "Investments", "Other"]

    private let directory: URL?
    private var suppressPersist = false

    struct Payload: Codable {
        var transactions: [FinanceTransaction]
        var monthlyBudgets: [String: Double]
        var subscriptions: [SubscriptionItem]
        var shoppingList: [ShoppingItem]
    }

    init(directory: URL? = nil, seedDefaults: Bool = true) {
        self.directory = directory
        if let saved = LocalStore.load(Payload.self, from: "finance", directory: directory) {
            suppressPersist = true
            transactions = saved.transactions
            monthlyBudgets = saved.monthlyBudgets
            subscriptions = saved.subscriptions
            shoppingList = saved.shoppingList
            suppressPersist = false
        } else if seedDefaults {
            suppressPersist = true
            transactions = [
                FinanceTransaction(title: "Sample Groceries", amount: 64.50, kind: .expense, category: "Food"),
                FinanceTransaction(title: "Sample Paycheck", amount: 2400, kind: .income, category: "Salary")
            ]
            subscriptions = [
                SubscriptionItem(name: "Cloud Storage", price: 2.99, cycle: .monthly, nextRenewal: Calendar.current.date(byAdding: .day, value: 12, to: Date()) ?? Date())
            ]
            suppressPersist = false
        }
    }

    var annualSubscriptionSpend: Double {
        subscriptions.reduce(0) { $0 + $1.price * $1.cycle.annualMultiplier }
    }

    var shoppingTotal: Double {
        shoppingList.reduce(0) { $0 + $1.price * Double($1.quantity) }
    }

    func totalForMonth(_ kind: TransactionKind, date: Date = Date()) -> Double {
        let cal = Calendar.current
        return transactions.filter {
            $0.kind == kind && cal.isDate($0.date, equalTo: date, toGranularity: .month)
        }.reduce(0) { $0 + $1.amount }
    }

    func spentByCategory(date: Date = Date()) -> [(category: String, total: Double)] {
        let cal = Calendar.current
        var map: [String: Double] = [:]
        for tx in transactions where tx.kind == .expense && cal.isDate(tx.date, equalTo: date, toGranularity: .month) {
            map[tx.category, default: 0] += tx.amount
        }
        return map.map { ($0.key, $0.value) }.sorted { $0.total > $1.total }
    }

    func transactionsCSV() -> String {
        var lines = ["Date,Kind,Category,Title,Amount,Note"]
        let f = ISO8601DateFormatter()
        for tx in transactions {
            let row = [
                f.string(from: tx.date),
                tx.kind.rawValue,
                FinanceEngine.escapeCSV(tx.category),
                FinanceEngine.escapeCSV(tx.title),
                String(format: "%.2f", tx.amount),
                FinanceEngine.escapeCSV(tx.note)
            ].joined(separator: ",")
            lines.append(row)
        }
        return lines.joined(separator: "\n")
    }

    func exportPayload() -> Payload {
        Payload(transactions: transactions, monthlyBudgets: monthlyBudgets, subscriptions: subscriptions, shoppingList: shoppingList)
    }

    func importPayload(_ payload: Payload) {
        suppressPersist = true
        transactions = payload.transactions
        monthlyBudgets = payload.monthlyBudgets
        subscriptions = payload.subscriptions
        shoppingList = payload.shoppingList
        suppressPersist = false
        persist()
    }

    private func persist() {
        guard !suppressPersist else { return }
        LocalStore.save(exportPayload(), as: "finance", directory: directory)
    }
}
