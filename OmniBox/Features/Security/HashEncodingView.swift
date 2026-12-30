import SwiftUI

struct HashEncodingView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case hashes = "Hashes", encode = "Encode", jwt = "JWT"
        var id: String { rawValue }
    }

    @State private var mode: Mode = .hashes
    @State private var input = "hello omnibox"
    @State private var hmacSecret = "secret"
    @State private var jwtInput = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { m in Text(m.rawValue).tag(m) }
                }
                .pickerStyle(.segmented)

                switch mode {
                case .hashes:
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Input text", text: $input, axis: .vertical).textFieldStyle(.roundedBorder)
                        TextField("HMAC Secret", text: $hmacSecret).textFieldStyle(.roundedBorder)
                        outputRow("MD5", CryptoEngine.md5(input))
                        outputRow("SHA-1", CryptoEngine.sha1(input))
                        outputRow("SHA-256", CryptoEngine.sha256(input))
                        outputRow("SHA-512", CryptoEngine.sha512(input))
                        outputRow("HMAC-SHA256", CryptoEngine.hmacSHA256(message: input, secret: hmacSecret))
                    }
                    .omniCard()
                case .encode:
                    VStack(alignment: .leading, spacing: 10) {
                        TextField("Input text", text: $input, axis: .vertical).textFieldStyle(.roundedBorder)
                        outputRow("Base64 Encode", CryptoEngine.base64Encode(input))
                        outputRow("Base64 Decode", CryptoEngine.base64Decode(input) ?? "(invalid base64)")
                        outputRow("Hex Encode", CryptoEngine.hexEncode(input))
                        outputRow("Hex Decode", CryptoEngine.hexDecode(input) ?? "(invalid hex)")
                        outputRow("URL Encode", CryptoEngine.urlEncode(input))
                        outputRow("URL Decode", CryptoEngine.urlDecode(input) ?? "(invalid url)")
                    }
                    .omniCard()
                case .jwt:
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Paste a JWT token (decoded locally, never sent anywhere)").font(.caption).foregroundStyle(.secondary)
                        TextEditor(text: $jwtInput).frame(minHeight: 100).font(.caption.monospaced())
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
                        if let decoded = CryptoEngine.decodeJWT(jwtInput) {
                            outputRow("Header", decoded.header)
                            outputRow("Payload", decoded.payload)
                            if let exp = decoded.expirationDate {
                                Text("Expires: \(exp.formatted()) (\(decoded.isExpired == true ? "EXPIRED" : "Valid"))")
                                    .font(.caption.bold())
                                    .foregroundStyle(decoded.isExpired == true ? .red : .green)
                            }
                            outputRow("Signature", decoded.signature)
                        } else if !jwtInput.isEmpty {
                            Text("Invalid JWT format.").font(.caption).foregroundStyle(.red)
                        }
                    }
                    .omniCard()
                }
            }
            .padding()
        }
        .omniBackground()
    }

    private func outputRow(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Spacer()
                CopyButton(text: value, label: "Copy").font(.caption)
            }
            Text(value).font(.caption.monospaced()).textSelection(.enabled)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}
