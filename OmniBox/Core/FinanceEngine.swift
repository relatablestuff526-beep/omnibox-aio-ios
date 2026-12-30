import Foundation

struct AmortizationRow: Identifiable {
    let id: Int // month
    let payment: Double
    let principal: Double
    let interest: Double
    let balance: Double
}

struct LoanSummary {
    let monthlyPayment: Double
    let totalInterest: Double
    let totalPaid: Double
    let monthsToPayoff: Int
    let schedule: [AmortizationRow]
}

struct GrowthPoint: Identifiable {
    let id: Int // year
    let balance: Double
    let contributed: Double
    let realBalance: Double
}

struct TipResult {
    let subtotal: Double
    let tax: Double
    let tip: Double
    let total: Double
    let perPerson: Double
}

enum FinanceEngine {
    static func loanSummary(
        principal: Double,
        annualRatePercent: Double,
        termYears: Double,
        extraMonthlyPayment: Double = 0
    ) -> LoanSummary {
        guard principal > 0, termYears > 0 else {
            return LoanSummary(monthlyPayment: 0, totalInterest: 0, totalPaid: 0, monthsToPayoff: 0, schedule: [])
        }
        let n = max(1, Int((termYears * 12).rounded()))
        let r = max(0, annualRatePercent) / 100.0 / 12.0
        let basePayment: Double
        if r == 0 {
            basePayment = principal / Double(n)
        } else {
            let factor = pow(1 + r, Double(n))
            basePayment = principal * (r * factor) / (factor - 1)
        }
        let payment = basePayment + max(0, extraMonthlyPayment)
        var balance = principal
        var totalInterest = 0.0
        var totalPaid = 0.0
        var schedule: [AmortizationRow] = []
        var month = 0
        while balance > 0.005 && month < n * 2 {
            month += 1
            let interest = balance * r
            var principalPaid = payment - interest
            if principalPaid >= balance {
                principalPaid = balance
            }
            let actualPayment = principalPaid + interest
            balance = max(0, balance - principalPaid)
            totalInterest += interest
            totalPaid += actualPayment
            schedule.append(AmortizationRow(id: month, payment: actualPayment, principal: principalPaid, interest: interest, balance: balance))
        }
        return LoanSummary(monthlyPayment: basePayment, totalInterest: totalInterest, totalPaid: totalPaid, monthsToPayoff: month, schedule: schedule)
    }

    static func compoundGrowth(
        initial: Double,
        monthlyContribution: Double,
        annualRatePercent: Double,
        years: Int,
        inflationPercent: Double = 0
    ) -> [GrowthPoint] {
        let count = max(1, min(60, years))
        let monthlyRate = annualRatePercent / 100.0 / 12.0
        var balance = max(0, initial)
        var contributed = max(0, initial)
        var points: [GrowthPoint] = [GrowthPoint(id: 0, balance: balance, contributed: contributed, realBalance: balance)]
        for y in 1...count {
            for _ in 0..<12 {
                balance = balance * (1 + monthlyRate) + max(0, monthlyContribution)
                contributed += max(0, monthlyContribution)
            }
            let inflationFactor = pow(1 + max(0, inflationPercent) / 100.0, Double(y))
            points.append(GrowthPoint(id: y, balance: balance, contributed: contributed, realBalance: balance / inflationFactor))
        }
        return points
    }

    static func splitBill(
        subtotal: Double,
        taxPercent: Double,
        tipPercent: Double,
        people: Int,
        tipOnPreTax: Bool = true,
        roundUpTotal: Bool = false
    ) -> TipResult {
        let safeSub = max(0, subtotal)
        let tax = safeSub * max(0, taxPercent) / 100.0
        let tipBase = tipOnPreTax ? safeSub : (safeSub + tax)
        let tip = tipBase * max(0, tipPercent) / 100.0
        var total = safeSub + tax + tip
        if roundUpTotal { total = ceil(total) }
        let count = max(1, people)
        return TipResult(subtotal: safeSub, tax: tax, tip: tip, total: total, perPerson: total / Double(count))
    }

    static func unitPrice(price: Double, quantity: Double) -> Double {
        guard quantity > 0 else { return 0 }
        return max(0, price) / quantity
    }

    static func escapeCSV(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") {
            return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        return field
    }
}
