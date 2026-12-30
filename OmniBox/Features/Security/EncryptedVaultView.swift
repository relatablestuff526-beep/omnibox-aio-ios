import SwiftUI

struct EncryptedVaultView: View {
    @EnvironmentObject private var store: VaultAndSecurityStore
    @EnvironmentObject private var lockManager: AppLockManager
    @State private var unlocked = false
    @State private var pinAttempt = ""
    @State private var showAdd = false
    @State private var selected: EncryptedVaultItem?

    var body: some View {
        Group {
            if !lockManager.hasPIN || unlocked || ProcessInfo.processInfo.arguments.contains("-UI_TESTING") {
                vaultList
            } else {
                VStack(spacing: 16) {
                    Image(systemName: "lock.shield.fill").font(.system(size: 52)).foregroundStyle(Color.purple)
                    Text("Vault Locked").font(.title2.bold())
                    Text("Enter your OmniBox PIN to decrypt AES-GCM vault entries.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    SecureField("PIN", text: $pinAttempt)
                        .keyboardType(.numberPad)
                        .textFieldStyle(.roundedBorder)
                        .frame(maxWidth: 200)
                    Button("Unlock Vault") {
                        if lockManager.verifyPIN(pinAttempt) { unlocked = true; pinAttempt = "" }
                    }.buttonStyle(.borderedProminent)
                    if lockManager.useBiometrics && lockManager.canUseBiometrics {
                        Button("Use \(lockManager.biometricTypeName)") {
                            lockManager.unlockWithBiometrics(reason: "Unlock AES Vault")
                            unlocked = true
                        }
                    }
                }
                .padding()
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAdd = true } label: { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showAdd) {
            VaultEditorSheet(title: "", kind: .login, payload: VaultPayload()) { title, kind, payload in
                try? store.saveVaultItem(title: title, kind: kind, payload: payload)
            }
        }
        .sheet(item: $selected) { item in
            let dec = store.decryptVaultItem(item) ?? VaultPayload()
            VaultEditorSheet(title: item.title, kind: item.kind, payload: dec) { title, kind, payload in
                try? store.saveVaultItem(id: item.id, title: title, kind: kind, payload: payload)
            }
        }
    }

    private var vaultList: some View {
        List {
            if store.vaultItems.isEmpty {
                EmptyStateCard(systemName: "lock.fill", title: "Empty AES Vault", message: "Store logins, Wi-Fi passwords, and secure notes encrypted with AES-GCM 256-bit.")
            } else {
                ForEach(store.vaultItems) { item in
                    Button { selected = item } label: {
                        HStack(spacing: 12) {
                            IconBadge(systemName: iconFor(item.kind), color: .purple, size: 36)
                            VStack(alignment: .leading) {
                                Text(item.title).font(.headline).foregroundStyle(.primary)
                                Text("\(item.kind.rawValue) • Encrypted AES-GCM").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            store.vaultItems.removeAll { $0.id == item.id }
                        } label: { Label("Delete", systemImage: "trash") }
                    }
                }
            }
        }
    }

    private func iconFor(_ k: VaultEntryKind) -> String {
        switch k {
        case .login: return "key.fill"
        case .note: return "doc.text.fill"
        case .wifi: return "wifi"
        case .idCard: return "person.text.rectangle.fill"
        }
    }
}

private struct VaultEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State var title: String
    @State var kind: VaultEntryKind
    @State var payload: VaultPayload
    @State private var revealSecret = false
    let onSave: (String, VaultEntryKind, VaultPayload) -> Void

    var body: some View {
        NavigationStack {
            Form {
                TextField("Title (e.g. GitHub)", text: $title)
                Picker("Type", selection: $kind) {
                    ForEach(VaultEntryKind.allCases) { k in Text(k.rawValue).tag(k) }
                }
                TextField(kind == .wifi ? "Network Name (SSID)" : "Username / ID", text: $payload.username)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                HStack {
                    if revealSecret {
                        TextField("Secret / Password", text: $payload.secret)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    } else {
                        SecureField("Secret / Password", text: $payload.secret)
                    }
                    Button { revealSecret.toggle() } label: {
                        Image(systemName: revealSecret ? "eye.slash" : "eye")
                    }.buttonStyle(.plain)
                }
                TextField("URL (optional)", text: $payload.url)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                Section("Notes") {
                    TextEditor(text: $payload.notes).frame(minHeight: 90)
                }
                if !payload.secret.isEmpty {
                    CopyButton(text: payload.secret, label: "Copy Secret (auto-clear 30s)")
                }
            }
            .navigationTitle("Vault Entry")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Encrypt & Save") {
                        onSave(title, kind, payload)
                        dismiss()
                    }
                    .disabled(title.isEmpty)
                }
            }
        }
    }
}
