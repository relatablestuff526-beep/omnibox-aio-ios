import XCTest
@testable import OmniBox

final class DevToolsAndHealthTests: XCTestCase {
    func testJSONAndRegexAndDiff() {
        switch DevToolsEngine.formatJSON("{\"b\":1,\"a\":2}", pretty: false) {
        case .success(let s): XCTAssertEqual(s, "{\"a\":2,\"b\":1}")
        case .failure: XCTFail("Valid JSON failed")
        }
        if case .success = DevToolsEngine.formatJSON("{bad json") {
            XCTFail("Invalid JSON should fail")
        }

        switch DevToolsEngine.regexTest(pattern: #"(\d{3})-(\d{4})"#, text: "Call 555-1234 or 888-9999") {
        case .success(let items):
            XCTAssertEqual(items.count, 2)
            XCTAssertEqual(items[0].groups, ["555", "1234"])
        case .failure(let err):
            XCTFail(err.localizedDescription)
        }

        let diff = DevToolsEngine.diffLines(old: "a\nb\nc", new: "a\nx\nc\nd")
        XCTAssertTrue(diff.contains { $0.kind == .removed && $0.text == "b" })
        XCTAssertTrue(diff.contains { $0.kind == .added && $0.text == "x" })
        XCTAssertTrue(diff.contains { $0.kind == .added && $0.text == "d" })
    }

    func testULIDLoremCronSanitizerMorseRoman() {
        XCTAssertEqual(DevToolsEngine.generateULID().count, 26)
        XCTAssertTrue(DevToolsEngine.loremIpsum(paragraphs: 2).contains("Lorem ipsum"))
        XCTAssertTrue(DevToolsEngine.explainCron("0 9 * * 1-5").contains("09:00"))
        XCTAssertTrue(DevToolsEngine.explainCron("0 9 * * 1-5").contains("weekdays"))

        let clean = DevToolsEngine.sanitizeURL("https://example.com/p?id=7&utm_source=x&fbclid=y&gclid=z")
        XCTAssertEqual(clean.clean, "https://example.com/p?id=7")
        XCTAssertEqual(clean.removed.count, 3)

        let morse = DevToolsEngine.encodeMorse("SOS HELP")
        XCTAssertEqual(DevToolsEngine.decodeMorse(morse), "SOS HELP")

        XCTAssertEqual(DevToolsEngine.toRoman(2026), "MMXXVI")
        XCTAssertEqual(DevToolsEngine.fromRoman("MMXXVI"), 2026)
        XCTAssertEqual(DevToolsEngine.fromRoman("INVALID"), nil)
    }

    func testHealthAndReferenceData() {
        let bmi = HealthEngine.bmi(weightKg: 70, heightCm: 175)
        XCTAssertEqual(bmi, 22.86, accuracy: 0.05)
        XCTAssertEqual(HealthEngine.bmiCategory(bmi), "Normal")

        let bmr = HealthEngine.bmr(weightKg: 70, heightCm: 175, ageYears: 30, sex: .male)
        XCTAssertEqual(bmr, 1648.75, accuracy: 0.1)
        let macros = HealthEngine.macros(calories: 2000)
        XCTAssertEqual(macros.proteinG, 150)
        XCTAssertEqual(macros.carbsG, 200)
        XCTAssertEqual(macros.fatG, 67)

        XCTAssertEqual(HealthEngine.oneRepMaxEpley(weight: 100, reps: 1), 100)
        XCTAssertEqual(HealthEngine.oneRepMaxEpley(weight: 100, reps: 30), 200, accuracy: 1e-6)
        XCTAssertEqual(HealthEngine.formatDuration(3661), "1:01:01")
        XCTAssertEqual(HealthEngine.wakeUpTimes(from: Date()).count, 3)

        XCTAssertEqual(ReferenceData.periodicTable.count, 118)
        XCTAssertEqual(ReferenceData.periodicTable.first?.symbol, "H")
        XCTAssertEqual(ReferenceData.periodicTable.last?.symbol, "Og")
        XCTAssertEqual(ReferenceData.natoPhonetic.count, 36)
    }
}
