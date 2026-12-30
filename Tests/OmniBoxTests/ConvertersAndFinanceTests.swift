import XCTest
@testable import OmniBox

final class ConvertersAndFinanceTests: XCTestCase {
    func testUnitConversions() {
        let m = UnitCategory.length.units.first { $0.abbr == "m" }!
        let ft = UnitCategory.length.units.first { $0.abbr == "ft" }!
        XCTAssertEqual(ConvertersEngine.convert(value: 1, from: m, to: ft, category: .length), 3.28084, accuracy: 1e-4)

        let c = UnitCategory.temperature.units.first { $0.abbr == "°C" }!
        let f = UnitCategory.temperature.units.first { $0.abbr == "°F" }!
        let k = UnitCategory.temperature.units.first { $0.abbr == "K" }!
        XCTAssertEqual(ConvertersEngine.convert(value: 100, from: c, to: f, category: .temperature), 212, accuracy: 1e-6)
        XCTAssertEqual(ConvertersEngine.convert(value: 0, from: c, to: k, category: .temperature), 273.15, accuracy: 1e-6)

        let mpg = UnitCategory.fuel.units.first { $0.abbr == "mpg" }!
        let l100 = UnitCategory.fuel.units.first { $0.abbr == "L/100km" }!
        XCTAssertEqual(ConvertersEngine.convert(value: 30, from: mpg, to: l100, category: .fuel), 7.84, accuracy: 0.05)

        XCTAssertEqual(UnitCategory.allCases.count, 13)
    }

    func testCurrencyAndRatiosAndDates() {
        let rates = ConvertersEngine.fallbackUSDRates
        let eur = ConvertersEngine.convertCurrency(amount: 100, from: "USD", to: "EUR", ratesUSD: rates)
        XCTAssertEqual(eur, 92.0, accuracy: 1e-6)
        XCTAssertEqual(ConvertersEngine.aspectRatioSimplified(width: 1920, height: 1080), "16:9")
        XCTAssertEqual(ConvertersEngine.percentChange(from: 80, to: 100), 25, accuracy: 1e-6)

        // Verify business days round-trip (Mon -> Fri = 4 steps forward, Mon + 5 business days = next Mon)
        var comps = DateComponents(year: 2026, month: 1, day: 5) // Monday
        let monday = Calendar.current.date(from: comps)!
        comps.day = 12 // Next Monday
        let nextMonday = Calendar.current.date(from: comps)!
        XCTAssertEqual(ConvertersEngine.businessDays(between: monday, and: nextMonday), 5)
        XCTAssertEqual(Calendar.current.isDate(ConvertersEngine.addBusinessDays(5, to: monday), inSameDayAs: nextMonday), true)
    }

    func testLoanCompoundTipAndCSV() {
        let loan = FinanceEngine.loanSummary(principal: 100_000, annualRatePercent: 6, termYears: 30)
        XCTAssertEqual(loan.monthlyPayment, 599.55, accuracy: 0.05)
        XCTAssertEqual(loan.monthsToPayoff, 360)

        let extraLoan = FinanceEngine.loanSummary(principal: 100_000, annualRatePercent: 6, termYears: 30, extraMonthlyPayment: 200)
        XCTAssertLessThan(extraLoan.totalInterest, loan.totalInterest)
        XCTAssertLessThan(extraLoan.monthsToPayoff, loan.monthsToPayoff)

        let zeroRate = FinanceEngine.loanSummary(principal: 1200, annualRatePercent: 0, termYears: 1)
        XCTAssertEqual(zeroRate.monthlyPayment, 100, accuracy: 1e-6)

        let growth = FinanceEngine.compoundGrowth(initial: 10_000, monthlyContribution: 0, annualRatePercent: 10, years: 10, inflationPercent: 2)
        XCTAssertEqual(growth.count, 11)
        XCTAssertGreaterThan(growth.last!.balance, growth.last!.realBalance)

        let tip = FinanceEngine.splitBill(subtotal: 100, taxPercent: 10, tipPercent: 20, people: 2, tipOnPreTax: true)
        XCTAssertEqual(tip.total, 130, accuracy: 1e-6)
        XCTAssertEqual(tip.perPerson, 65, accuracy: 1e-6)

        XCTAssertEqual(FinanceEngine.unitPrice(price: 5, quantity: 20), 0.25, accuracy: 1e-6)
        XCTAssertEqual(FinanceEngine.escapeCSV("a, \"b\""), "\"a, \"\"b\"\"\"")
    }
}
