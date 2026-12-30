import CryptoKit
import Foundation
import Security

enum CryptoEngine {
    // MARK: - Digests & HMAC
    static func md5(_ text: String) -> String {
        Insecure.MD5.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func sha1(_ text: String) -> String {
        Insecure.SHA1.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func sha256(_ text: String) -> String {
        SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func sha512(_ text: String) -> String {
        SHA512.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func hmacSHA256(message: String, secret: String) -> String {
        let key = SymmetricKey(data: Data(secret.utf8))
        let mac = HMAC<SHA256>.authenticationCode(for: Data(message.utf8), using: key)
        return mac.map { String(format: "%02x", $0) }.joined()
    }

    // MARK: - AES-GCM Encryption
    static func generateSymmetricKeyData() -> Data {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes)
    }

    static func encryptAESGCM(plaintext: String, keyData: Data) throws -> Data {
        let key = SymmetricKey(data: keyData)
        let sealed = try AES.GCM.seal(Data(plaintext.utf8), using: key)
        guard let combined = sealed.combined else {
            throw NSError(domain: "CryptoEngine", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to combine ciphertext"])
        }
        return combined
    }

    static func decryptAESGCM(combined: Data, keyData: Data) throws -> String {
        let key = SymmetricKey(data: keyData)
        let box = try AES.GCM.SealedBox(combined: combined)
        let opened = try AES.GCM.open(box, using: key)
        guard let str = String(data: opened, encoding: .utf8) else {
            throw NSError(domain: "CryptoEngine", code: 2, userInfo: [NSLocalizedDescriptionKey: "UTF-8 decode failed"])
        }
        return str
    }

    // MARK: - Encodings
    static func base64Encode(_ text: String) -> String {
        Data(text.utf8).base64EncodedString()
    }

    static func base64Decode(_ text: String) -> String? {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = Data(base64Encoded: cleaned) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func hexEncode(_ text: String) -> String {
        Data(text.utf8).map { String(format: "%02x", $0) }.joined()
    }

    static func hexDecode(_ hex: String) -> String? {
        let clean = hex.filter { !$0.isWhitespace }
        guard clean.count % 2 == 0 else { return nil }
        var bytes: [UInt8] = []
        var idx = clean.startIndex
        while idx < clean.endIndex {
            let next = clean.index(idx, offsetBy: 2)
            guard let byte = UInt8(clean[idx..<next], radix: 16) else { return nil }
            bytes.append(byte)
            idx = next
        }
        return String(data: Data(bytes), encoding: .utf8)
    }

    static func urlEncode(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? text
    }

    static func urlDecode(_ text: String) -> String? {
        text.removingPercentEncoding
    }

    // MARK: - JWT Decoder
    struct DecodedJWT {
        let header: String
        let payload: String
        let signature: String
        let expirationDate: Date?
        let isExpired: Bool?
    }

    static func decodeJWT(_ token: String) -> DecodedJWT? {
        let parts = token.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".")
        guard parts.count >= 2,
              let hData = base64URLDecode(String(parts[0])),
              let pData = base64URLDecode(String(parts[1])) else {
            return nil
        }
        let header = prettyJSON(from: hData)
        let payload = prettyJSON(from: pData)
        let sig = parts.count >= 3 ? String(parts[2]) : ""
        var expDate: Date?
        var expired: Bool?
        if let obj = try? JSONSerialization.jsonObject(with: pData) as? [String: Any],
           let exp = obj["exp"] as? Double {
            let d = Date(timeIntervalSince1970: exp)
            expDate = d
            expired = d < Date()
        }
        return DecodedJWT(header: header, payload: payload, signature: sig, expirationDate: expDate, isExpired: expired)
    }

    private static func base64URLDecode(_ input: String) -> Data? {
        var str = input
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let rem = str.count % 4
        if rem > 0 { str += String(repeating: "=", count: 4 - rem) }
        return Data(base64Encoded: str)
    }

    private static func prettyJSON(from data: Data) -> String {
        guard let obj = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]),
              let s = String(data: pretty, encoding: .utf8) else {
            return String(data: data, encoding: .utf8) ?? ""
        }
        return s
    }

    // MARK: - Password & Passphrase Generator
    struct PasswordOptions {
        var length: Int = 20
        var includeUpper: Bool = true
        var includeLower: Bool = true
        var includeDigits: Bool = true
        var includeSymbols: Bool = true
        var avoidAmbiguous: Bool = true
    }

    static func generatePassword(_ opts: PasswordOptions) -> String {
        var pool = ""
        let upper = opts.avoidAmbiguous ? "ABCDEFGHJKLMNPQRSTUVWXYZ" : "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
        let lower = opts.avoidAmbiguous ? "abcdefghijkmnpqrstuvwxyz" : "abcdefghijklmnopqrstuvwxyz"
        let digits = opts.avoidAmbiguous ? "23456789" : "0123456789"
        let symbols = "!@#$%^&*()-_=+[]{};:,.?"

        if opts.includeUpper { pool += upper }
        if opts.includeLower { pool += lower }
        if opts.includeDigits { pool += digits }
        if opts.includeSymbols { pool += symbols }
        if pool.isEmpty { pool = lower + digits }

        let chars = Array(pool)
        let targetLen = max(4, min(128, opts.length))
        return String((0..<targetLen).map { _ in chars[secureRandomIndex(upperBound: chars.count)] })
    }

    static func generatePassphrase(wordCount: Int = 4, separator: String = "-", capitalize: Bool = true) -> String {
        let words = ReferenceData.passphraseWords
        let count = max(3, min(10, wordCount))
        return (0..<count).map { _ in
            let w = words[secureRandomIndex(upperBound: words.count)]
            return capitalize ? w.capitalized : w
        }.joined(separator: separator)
    }

    static func passwordEntropyBits(_ password: String) -> Double {
        guard !password.isEmpty else { return 0 }
        var pool = 0
        if password.contains(where: { $0.isLowercase }) { pool += 26 }
        if password.contains(where: { $0.isUppercase }) { pool += 26 }
        if password.contains(where: { $0.isNumber }) { pool += 10 }
        if password.contains(where: { !$0.isLetter && !$0.isNumber }) { pool += 32 }
        if pool == 0 { pool = 26 }
        return Double(password.count) * log2(Double(pool))
    }

    static func passwordStrengthLabel(bits: Double) -> String {
        switch bits {
        case ..<28: return "Very Weak"
        case 28..<45: return "Weak"
        case 45..<65: return "Fair"
        case 65..<90: return "Strong"
        default: return "Very Strong"
        }
    }

    private static func secureRandomIndex(upperBound: Int) -> Int {
        guard upperBound > 1 else { return 0 }
        var value: UInt32 = 0
        _ = SecRandomCopyBytes(kSecRandomDefault, MemoryLayout<UInt32>.size, &value)
        return Int(value) % upperBound
    }

    // MARK: - Base32 & RFC 6238 TOTP
    static func base32Decode(_ input: String) -> Data? {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var lookup: [Character: Int] = [:]
        for (i, ch) in alphabet.enumerated() { lookup[ch] = i }

        let cleaned = input.uppercased().filter { !$0.isWhitespace && $0 != "=" && $0 != "-" }
        guard !cleaned.isEmpty else { return nil }

        var buffer = 0
        var bitsLeft = 0
        var out: [UInt8] = []
        for ch in cleaned {
            guard let val = lookup[ch] else { return nil }
            buffer = (buffer << 5) | val
            bitsLeft += 5
            if bitsLeft >= 8 {
                bitsLeft -= 8
                out.append(UInt8((buffer >> bitsLeft) & 0xFF))
            }
        }
        return Data(out)
    }

    enum TOTPAlgorithm: String, CaseIterable, Codable, Identifiable {
        case sha1 = "SHA1"
        case sha256 = "SHA256"
        case sha512 = "SHA512"
        var id: String { rawValue }
    }

    static func generateTOTP(
        secretBase32: String,
        date: Date = Date(),
        period: Int = 30,
        digits: Int = 6,
        algorithm: TOTPAlgorithm = .sha1
    ) -> String? {
        guard let keyData = base32Decode(secretBase32), period > 0, (6...8).contains(digits) else {
            return nil
        }
        let counter = UInt64(max(0, Int64(date.timeIntervalSince1970) / Int64(period)))
        var bigEndian = counter.bigEndian
        let counterData = Data(bytes: &bigEndian, count: MemoryLayout<UInt64>.size)
        let symKey = SymmetricKey(data: keyData)

        let digestBytes: [UInt8]
        switch algorithm {
        case .sha1:
            digestBytes = Array(HMAC<Insecure.SHA1>.authenticationCode(for: counterData, using: symKey))
        case .sha256:
            digestBytes = Array(HMAC<SHA256>.authenticationCode(for: counterData, using: symKey))
        case .sha512:
            digestBytes = Array(HMAC<SHA512>.authenticationCode(for: counterData, using: symKey))
        }

        let offset = Int(digestBytes[digestBytes.count - 1] & 0x0F)
        let truncated =
            (UInt32(digestBytes[offset] & 0x7F) << 24) |
            (UInt32(digestBytes[offset + 1]) << 16) |
            (UInt32(digestBytes[offset + 2]) << 8) |
            UInt32(digestBytes[offset + 3])

        let mod = UInt32(pow(10.0, Double(digits)))
        let code = truncated % mod
        return String(format: "%0\(digits)u", code)
    }

    static func totpRemainingSeconds(date: Date = Date(), period: Int = 30) -> Int {
        guard period > 0 else { return 0 }
        let sec = Int(date.timeIntervalSince1970) % period
        return period - sec
    }

    static func parseOTPAuthURI(_ uri: String) -> (issuer: String, account: String, secret: String, digits: Int, period: Int, algo: TOTPAlgorithm)? {
        guard let url = URL(string: uri), url.scheme == "otpauth",
              let comps = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let secret = comps.queryItems?.first(where: { $0.name == "secret" })?.value else {
            return nil
        }
        let label = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let parts = label.split(separator: ":", maxSplits: 1).map(String.init)
        let issuerParam = comps.queryItems?.first(where: { $0.name == "issuer" })?.value
        let issuer = issuerParam ?? (parts.count > 1 ? parts[0] : "Account")
        let account = parts.count > 1 ? parts[1].trimmingCharacters(in: .whitespaces) : label
        let digits = Int(comps.queryItems?.first(where: { $0.name == "digits" })?.value ?? "6") ?? 6
        let period = Int(comps.queryItems?.first(where: { $0.name == "period" })?.value ?? "30") ?? 30
        let algoStr = (comps.queryItems?.first(where: { $0.name == "algorithm" })?.value ?? "SHA1").uppercased()
        let algo = TOTPAlgorithm(rawValue: algoStr) ?? .sha1
        return (issuer, account, secret, digits, period, algo)
    }
}
