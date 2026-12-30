import XCTest
@testable import OmniBox

final class CryptoEngineTests: XCTestCase {
    func testDigestsAndHMAC() {
        XCTAssertEqual(CryptoEngine.md5("hello"), "5d41402abc4b2a76b9719d911017c592")
        XCTAssertEqual(CryptoEngine.sha1("hello"), "aaf4c61ddcc5e8a2dabede0f3b482cd9aea9434d")
        XCTAssertEqual(CryptoEngine.sha256("hello"), "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
        XCTAssertEqual(CryptoEngine.sha512("hello").count, 128)
        XCTAssertEqual(CryptoEngine.hmacSHA256(message: "msg", secret: "key").count, 64)
    }

    func testAESGCMRoundTripAndTamperDetection() throws {
        let key = CryptoEngine.generateSymmetricKeyData()
        let otherKey = CryptoEngine.generateSymmetricKeyData()
        let secret = "OmniBox Ultra Secret 🔑"
        let sealed = try CryptoEngine.encryptAESGCM(plaintext: secret, keyData: key)
        XCTAssertEqual(try CryptoEngine.decryptAESGCM(combined: sealed, keyData: key), secret)
        XCTAssertThrowsError(try CryptoEngine.decryptAESGCM(combined: sealed, keyData: otherKey))
    }

    func testEncodingsAndJWT() {
        let s = "Hello, OmniBox 2026!"
        XCTAssertEqual(CryptoEngine.base64Decode(CryptoEngine.base64Encode(s)), s)
        XCTAssertEqual(CryptoEngine.hexDecode(CryptoEngine.hexEncode(s)), s)
        XCTAssertEqual(CryptoEngine.urlDecode(CryptoEngine.urlEncode("a b&c")), "a b&c")

        // Header {"alg":"HS256","typ":"JWT"}, Payload {"sub":"123","exp":4102444800}
        let headerB64 = Data("{\"alg\":\"HS256\",\"typ\":\"JWT\"}".utf8).base64EncodedString()
            .replacingOccurrences(of: "=", with: "")
        let payloadB64 = Data("{\"sub\":\"123\",\"exp\":4102444800}".utf8).base64EncodedString()
            .replacingOccurrences(of: "=", with: "")
        let jwt = "\(headerB64).\(payloadB64).sig"
        let decoded = CryptoEngine.decodeJWT(jwt)
        XCTAssertNotNil(decoded)
        XCTAssertTrue(decoded?.payload.contains("123") == true)
        XCTAssertEqual(decoded?.isExpired, false)
    }

    func testPasswordAndPassphrase() {
        let pw = CryptoEngine.generatePassword(.init(length: 24, includeUpper: true, includeLower: true, includeDigits: true, includeSymbols: true, avoidAmbiguous: true))
        XCTAssertEqual(pw.count, 24)
        XCTAssertFalse(pw.contains("O") || pw.contains("0") || pw.contains("l"))
        XCTAssertGreaterThan(CryptoEngine.passwordEntropyBits(pw), 80)

        let phrase = CryptoEngine.generatePassphrase(wordCount: 5, separator: "-", capitalize: true)
        XCTAssertEqual(phrase.split(separator: "-").count, 5)
    }

    func testRFC6238TOTPVector() {
        // RFC 6238 test secret ASCII "12345678901234567890" -> Base32 "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"
        let secret = "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"
        let code59 = CryptoEngine.generateTOTP(secretBase32: secret, date: Date(timeIntervalSince1970: 59), period: 30, digits: 8, algorithm: .sha1)
        XCTAssertEqual(code59, "94287082")

        let code1111111109 = CryptoEngine.generateTOTP(secretBase32: secret, date: Date(timeIntervalSince1970: 1_111_111_109), period: 30, digits: 8, algorithm: .sha1)
        XCTAssertEqual(code1111111109, "07081804")

        let uri = "otpauth://totp/GitHub:alice@example.com?secret=\(secret)&issuer=GitHub&digits=6&period=30"
        let parsed = CryptoEngine.parseOTPAuthURI(uri)
        XCTAssertEqual(parsed?.issuer, "GitHub")
        XCTAssertEqual(parsed?.account, "alice@example.com")
        XCTAssertEqual(parsed?.secret, secret)
    }
}
