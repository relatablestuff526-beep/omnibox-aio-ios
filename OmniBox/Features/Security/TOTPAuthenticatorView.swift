import SwiftUI

struct TOTPAuthenticatorView: View {
    @EnvironmentObject private var store: VaultAndSecurityStore
    @State private var showAdd = false
    @State private var issuer = ""
    @State private var account = ""
    @State private var secret = ""
    @State private var uriInput = ""
    @State private var algo: CryptoEngine.TOTPAlgorithm = .sha1
    @State private var now = Date()

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        List {
            if store.totpAccounts.isEmpty {
                EmptyStateCard(systemName: "shield.checkered", title: "No 2FA Accounts", message: "Tap + to add a Base32 secret or paste an otpauth:// URI.")
            } else {
                ForEach(store.totpAccounts) { acc in
                    let code = CryptoEngine.generateTOTP(secretBase32: acc.secretBase32, date: now, period: acc.period, digits: acc.digits, algorithm: acc.algorithm) ?? "------"
                    let rem = CryptoEngine.totpRemainingSeconds(date: now, period: acc.period)
                    let frac = Double(rem) / Double(max(1, acc.period))
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().stroke(Color(uiColor: .tertiarySystemFill), lineWidth: 4)
                            Circle()
                                .trim(from: 0, to: frac)
                                .stroke(rem <= 5 ? Color.red : Color.accentColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text("\(rem)").font(.caption2.bold().monospacedDigit())
                        }
                        .frame(width: 38, height: 38)

                        VStack(alignment: .leading) {
                            Text(acc.issuer).font(.headline)
                            Text(acc.accountName).font(.caption).foregroundStyle(.secondary)
                            Text(formatCode(code))
                                .font(.title2.weight(.bold).monospaced())
                                .foregroundStyle(rem <= 5 ? Color.red : Color.primary)
                        }
                        Spacer()
                        Button {
                            ClipboardHelper.copy(code, autoClearAfter: 30)
                        } label: { Image(systemName: "doc.on.doc") }
                        .buttonStyle(.bordered)
                    }
                    .padding(.vertical, 4)
                    .swipeActions {
                        Button(role: .destructive) {
                            store.totpAccounts.removeAll { $0.id == acc.id }
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
        }
        .onReceive(ticker) { now = $0 }
        .toolbar {
            ToolbarItem(placement: .primaryAction) { Button { showAdd = true } label: { Image(systemName: "plus") } }
        }
        .sheet(isPresented: $showAdd) {
            NavigationStack {
                Form {
                    Section("Paste otpauth:// URI (optional)") {
                        TextField("otpauth://totp/…", text: $uriInput)
                            .autocorrectionDisabled().textInputAutocapitalization(.never)
                        Button("Parse URI") {
                            if let p = CryptoEngine.parseOTPAuthURI(uriInput) {
                                issuer = p.issuer; account = p.account; secret = p.secret; algo = p.algo
                            }
                        }
                    }
                    Section("Manual Entry") {
                        TextField("Issuer (e.g. GitHub)", text: $issuer)
                        TextField("Account / Email", text: $account)
                        TextField("Base32 Secret Key", text: $secret)
                            .autocorrectionDisabled().textInputAutocapitalization(.characters)
                        Picker("Algorithm", selection: $algo) {
                            ForEach(CryptoEngine.TOTPAlgorithm.allCases) { a in Text(a.rawValue).tag(a) }
                        }
                    }
                }
                .navigationTitle("Add 2FA Code")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel") { showAdd = false } }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.totpAccounts.append(TOTPAccount(issuer: issuer, accountName: account, secretBase32: secret, algorithm: algo))
                            issuer = ""; account = ""; secret = ""; uriInput = ""; showAdd = false
                        }
                        .disabled(issuer.isEmpty || CryptoEngine.base32Decode(secret) == nil)
                    }
                }
            }
        }
    }

    private func formatCode(_ code: String) -> String {
        guard code.count == 6 else { return code }
        let idx = code.index(code.startIndex, offsetBy: 3)
        return "\(code[..<idx]) \(code[idx...])"
    }
}
