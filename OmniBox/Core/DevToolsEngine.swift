import Foundation

enum DevToolsEngine {
    // MARK: - JSON Formatter / Validator / Minifier
    static func formatJSON(_ raw: String, pretty: Bool = true) -> Result<String, NSError> {
        guard let data = raw.data(using: .utf8) else {
            return .failure(NSError(domain: "JSON", code: 1, userInfo: [NSLocalizedDescriptionKey: "Invalid UTF-8"]))
        }
        do {
            let obj = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
            let opts: JSONSerialization.WritingOptions = pretty ? [.prettyPrinted, .sortedKeys, .fragmentsAllowed] : [.sortedKeys, .fragmentsAllowed]
            let out = try JSONSerialization.data(withJSONObject: obj, options: opts)
            return .success(String(data: out, encoding: .utf8) ?? "")
        } catch let err as NSError {
            return .failure(err)
        }
    }

    // MARK: - Regex Tester
    struct RegexMatchItem: Identifiable {
        let id = UUID()
        let match: String
        let location: Int
        let length: Int
        let groups: [String]
    }

    static func regexTest(pattern: String, text: String, caseInsensitive: Bool = false) -> Result<[RegexMatchItem], Error> {
        do {
            var opts: NSRegularExpression.Options = []
            if caseInsensitive { opts.insert(.caseInsensitive) }
            let regex = try NSRegularExpression(pattern: pattern, options: opts)
            let ns = text as NSString
            let range = NSRange(location: 0, length: ns.length)
            let matches = regex.matches(in: text, options: [], range: range)
            let items = matches.map { m -> RegexMatchItem in
                let full = ns.substring(with: m.range)
                var groups: [String] = []
                if m.numberOfRanges > 1 {
                    for g in 1..<m.numberOfRanges {
                        let r = m.range(at: g)
                        groups.append(r.location != NSNotFound ? ns.substring(with: r) : "")
                    }
                }
                return RegexMatchItem(match: full, location: m.range.location, length: m.range.length, groups: groups)
            }
            return .success(items)
        } catch {
            return .failure(error)
        }
    }

    static func regexReplace(pattern: String, text: String, template: String, caseInsensitive: Bool = false) -> Result<String, Error> {
        do {
            var opts: NSRegularExpression.Options = []
            if caseInsensitive { opts.insert(.caseInsensitive) }
            let regex = try NSRegularExpression(pattern: pattern, options: opts)
            let range = NSRange(location: 0, length: (text as NSString).length)
            return .success(regex.stringByReplacingMatches(in: text, options: [], range: range, withTemplate: template))
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Line Diff
    enum DiffKind {
        case equal, added, removed
    }

    struct DiffLine: Identifiable, Equatable {
        let id = UUID()
        let kind: DiffKind
        let text: String

        static func == (lhs: DiffLine, rhs: DiffLine) -> Bool {
            lhs.kind == rhs.kind && lhs.text == rhs.text
        }
    }

    static func diffLines(old: String, new: String) -> [DiffLine] {
        let a = old.components(separatedBy: .newlines)
        let b = new.components(separatedBy: .newlines)
        let m = a.count, n = b.count
        // Guard very large inputs cleanly
        if m * n > 250_000 {
            var out: [DiffLine] = a.map { DiffLine(kind: .removed, text: $0) }
            out.append(contentsOf: b.map { DiffLine(kind: .added, text: $0) })
            return out
        }
        var dp = Array(repeating: Array(repeating: 0, count: n + 1), count: m + 1)
        if m > 0 && n > 0 {
            for i in stride(from: m - 1, through: 0, by: -1) {
                for j in stride(from: n - 1, through: 0, by: -1) {
                    if a[i] == b[j] {
                        dp[i][j] = dp[i + 1][j + 1] + 1
                    } else {
                        dp[i][j] = max(dp[i + 1][j], dp[i][j + 1])
                    }
                }
            }
        }
        var result: [DiffLine] = []
        var i = 0, j = 0
        while i < m && j < n {
            if a[i] == b[j] {
                result.append(DiffLine(kind: .equal, text: a[i]))
                i += 1; j += 1
            } else if dp[i + 1][j] >= dp[i][j + 1] {
                result.append(DiffLine(kind: .removed, text: a[i]))
                i += 1
            } else {
                result.append(DiffLine(kind: .added, text: b[j]))
                j += 1
            }
        }
        while i < m { result.append(DiffLine(kind: .removed, text: a[i])); i += 1 }
        while j < n { result.append(DiffLine(kind: .added, text: b[j])); j += 1 }
        return result
    }

    // MARK: - UUID / ULID / Lorem Ipsum
    static func generateULID(date: Date = Date()) -> String {
        let alphabet = Array("0123456789ABCDEFGHJKMNPQRSTVWXYZ")
        var time = UInt64(max(0, Int64(date.timeIntervalSince1970 * 1000)))
        var timeChars = Array(repeating: Character("0"), count: 10)
        for i in stride(from: 9, through: 0, by: -1) {
            timeChars[i] = alphabet[Int(time & 31)]
            time >>= 5
        }
        var randChars: [Character] = []
        for _ in 0..<16 {
            randChars.append(alphabet[Int.random(in: 0..<32)])
        }
        return String(timeChars) + String(randChars)
    }

    private static let loremWords = [
        "lorem", "ipsum", "dolor", "sit", "amet", "consectetur", "adipiscing", "elit",
        "sed", "do", "eiusmod", "tempor", "incididunt", "ut", "labore", "et", "dolore",
        "magna", "aliqua", "enim", "ad", "minim", "veniam", "quis", "nostrud",
        "exercitation", "ullamco", "laboris", "nisi", "aliquip", "ex", "ea", "commodo",
        "consequat", "duis", "aute", "irure", "in", "reprehenderit", "voluptate",
        "velit", "esse", "cillum", "eu", "fugiat", "nulla", "pariatur", "excepteur",
        "sint", "occaecat", "cupidatat", "non", "proident", "sunt", "culpa", "qui",
        "officia", "deserunt", "mollit", "anim", "id", "est", "laborum"
    ]

    static func loremIpsum(paragraphs: Int = 2, sentencesPerParagraph: Int = 4) -> String {
        let pCount = max(1, min(15, paragraphs))
        let sCount = max(1, min(10, sentencesPerParagraph))
        var out: [String] = []
        for p in 0..<pCount {
            var sents: [String] = []
            for s in 0..<sCount {
                let len = Int.random(in: 8...14)
                var words: [String] = (p == 0 && s == 0) ? ["Lorem", "ipsum", "dolor", "sit", "amet"] : []
                while words.count < len {
                    words.append(loremWords.randomElement() ?? "lorem")
                }
                if var first = words.first {
                    first = first.prefix(1).uppercased() + first.dropFirst()
                    words[0] = first
                }
                sents.append(words.joined(separator: " ") + ".")
            }
            out.append(sents.joined(separator: " "))
        }
        return out.joined(separator: "\n\n")
    }

    // MARK: - Cron Expression Explainer
    static func explainCron(_ expr: String) -> String {
        let parts = expr.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard parts.count == 5 else {
            return "Enter a standard 5-field cron expression: minute hour day-of-month month day-of-week (e.g. 0 9 * * 1-5)"
        }
        let minute = parts[0], hour = parts[1], dom = parts[2], month = parts[3], dow = parts[4]
        let descMin = describeCronField(minute, unit: "minute", zeroMean: "at minute 0")
        let descHour = describeCronField(hour, unit: "hour", zeroMean: "every hour")
        let descDom = dom == "*" ? "every day" : "on day \(dom) of the month"
        let descMonth = month == "*" ? "" : " in month \(month)"
        let descDow = describeDOW(dow)
        var summary = "Runs "
        if minute.allSatisfy(\.isNumber) && hour.allSatisfy(\.isNumber) {
            summary += String(format: "at %02d:%02d", Int(hour) ?? 0, Int(minute) ?? 0)
        } else {
            summary += "\(descMin), \(descHour)"
        }
        if !descDow.isEmpty {
            summary += " \(descDow)"
        } else if dom != "*" {
            summary += " \(descDom)"
        } else {
            summary += " every day"
        }
        summary += descMonth
        return summary + "."
    }

    private static func describeCronField(_ field: String, unit: String, zeroMean: String) -> String {
        if field == "*" { return "every \(unit)" }
        if field.hasPrefix("*/") { return "every \(field.dropFirst(2)) \(unit)s" }
        if field == "0" { return zeroMean }
        return "at \(unit) \(field)"
    }

    private static func describeDOW(_ dow: String) -> String {
        if dow == "*" { return "" }
        if dow == "1-5" { return "on weekdays (Mon–Fri)" }
        if dow == "0,6" || dow == "6,0" || dow == "6-7" { return "on weekends" }
        let names = ["0": "Sun", "1": "Mon", "2": "Tue", "3": "Wed", "4": "Thu", "5": "Fri", "6": "Sat", "7": "Sun"]
        let mapped = dow.split(separator: ",").map { names[String($0)] ?? String($0) }
        return "on " + mapped.joined(separator: ", ")
    }

    // MARK: - Tracking Link Sanitizer
    static let trackingParams: Set<String> = [
        "fbclid", "gclid", "dclid", "msclkid", "twclid", "yclid", "igshid", "mc_cid", "mc_eid",
        "mkt_tok", "ref", "ref_src", "ref_url", "spm", "si", "feature", "s", "t", "vero_id",
        "_hsenc", "_hsmi", "hsctatracking", "oly_anon_id", "oly_enc_id", "wickedid"
    ]

    static func sanitizeURL(_ raw: String) -> (clean: String, removed: [String]) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var comps = URLComponents(string: trimmed), let items = comps.queryItems, !items.isEmpty else {
            return (trimmed, [])
        }
        var kept: [URLQueryItem] = []
        var removed: [String] = []
        for item in items {
            let lower = item.name.lowercased()
            if lower.hasPrefix("utm_") || lower.hasPrefix("ga_") || lower.hasPrefix("pk_") || trackingParams.contains(lower) {
                removed.append(item.name)
            } else {
                kept.append(item)
            }
        }
        comps.queryItems = kept.isEmpty ? nil : kept
        return (comps.string ?? trimmed, removed)
    }

    // MARK: - Morse Code
    static let morseMap: [Character: String] = [
        "A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.",
        "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..",
        "M": "--", "N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.",
        "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
        "Y": "-.--", "Z": "--..",
        "0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-",
        "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----.",
        ".": ".-.-.-", ",": "--..--", "?": "..--..", "!": "-.-.--", "/": "-..-.",
        "@": ".--.-.", "-": "-....-"
    ]

    static func encodeMorse(_ text: String) -> String {
        text.uppercased().split(separator: " ", omittingEmptySubsequences: true).map { word in
            word.compactMap { morseMap[$0] }.joined(separator: " ")
        }.joined(separator: " / ")
    }

    static func decodeMorse(_ morse: String) -> String {
        let rev = Dictionary(uniqueKeysWithValues: morseMap.map { ($1, String($0)) })
        return morse.components(separatedBy: "/").map { word in
            word.split(whereSeparator: { $0.isWhitespace }).compactMap { rev[String($0)] }.joined()
        }.filter { !$0.isEmpty }.joined(separator: " ")
    }

    // MARK: - Roman Numerals
    static func toRoman(_ number: Int) -> String {
        guard (1...3999).contains(number) else { return "Range: 1–3999" }
        let table: [(Int, String)] = [
            (1000, "M"), (900, "CM"), (500, "D"), (400, "CD"),
            (100, "C"), (90, "XC"), (50, "L"), (40, "XL"),
            (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")
        ]
        var n = number
        var out = ""
        for (val, sym) in table {
            while n >= val {
                out += sym
                n -= val
            }
        }
        return out
    }

    static func fromRoman(_ roman: String) -> Int? {
        let values: [Character: Int] = ["I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000]
        let chars = Array(roman.uppercased().trimmingCharacters(in: .whitespaces))
        guard !chars.isEmpty else { return nil }
        var total = 0
        var prev = 0
        for ch in chars.reversed() {
            guard let val = values[ch] else { return nil }
            if val < prev { total -= val } else { total += val }
            prev = val
        }
        return total > 0 && total <= 3999 ? total : nil
    }
}
