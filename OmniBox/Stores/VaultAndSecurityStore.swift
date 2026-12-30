import Foundation

enum VaultEntryKind: String, CaseIterable, Codable, Identifiable {
    case login = "Login"
    case note = "Secure Note"
    case wifi = "Wi-Fi Card"
    case idCard = "ID / Card"
    var id: String { rawValue }
}

struct VaultPayload: Codable, Hashable {
    var username: String = ""
    var secret: String = ""
    var url: String = ""
    var notes: String = ""
}

struct EncryptedVaultItem: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var title: String
    var kind: VaultEntryKind
    var ciphertextBase64: String
    var updatedAt: Date = Date()
}

struct TOTPAccount: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var issuer: String
    var accountName: String
    var secretBase32: String
    var digits: Int = 6
    var period: Int = 30
    var algorithm: CryptoEngine.TOTPAlgorithm = .sha1
}

struct SavedPalette: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var hexColors: [String]
}

@MainActor
final class VaultAndSecurityStore: ObservableObject {
    private static let masterKeyAccount = "omnibox.vault.masterKey"

    @Published var vaultItems: [EncryptedVaultItem] = [] { didSet { persist() } }
    @Published var totpAccounts: [TOTPAccount] = [] { didSet { persist() } }
    @Published var palettes: [SavedPalette] = [] { didSet { persist() } }

    private let directory: URL?
    private let overrideKeyData: Data?
    private var suppressPersist = false

    struct Payload: Codable {
        var vaultItems: [EncryptedVaultItem]
        var totpAccounts: [TOTPAccount]
        var palettes: [SavedPalette]
    }

    init(directory: URL? = nil, overrideKeyData: Data? = nil) {
        self.directory = directory
        self.overrideKeyData = overrideKeyData
        if let saved = LocalStore.load(Payload.self, from: "security", directory: directory) {
            suppressPersist = true
            vaultItems = saved.vaultItems
            totpAccounts = saved.totpAccounts
            palettes = saved.palettes
            suppressPersist = false
        } else {
            suppressPersist = true
            palettes = [
                SavedPalette(name: "Omni Aurora", hexColors: ["#4F6CF7", "#8B5CF6", "#06B6D4", "#10B981"])
            ]
            suppressPersist = false
        }
    }

    private func masterKey() -> Data {
        if let overrideKeyData { return overrideKeyData }
        if let existing = KeychainHelper.loadData(forKey: Self.masterKeyAccount), existing.count == 32 {
            return existing
        }
        let fresh = CryptoEngine.generateSymmetricKeyData()
        KeychainHelper.saveData(fresh, forKey: Self.masterKeyAccount)
        return fresh
    }

    func saveVaultItem(id: UUID? = nil, title: String, kind: VaultEntryKind, payload: VaultPayload) throws {
        let jsonData = try JSONEncoder().encode(payload)
        let jsonStr = String(data: jsonData, encoding: .utf8) ?? "{}"
        let sealed = try CryptoEngine.encryptAESGCM(plaintext: jsonStr, keyData: masterKey())
        let b64 = sealed.base64EncodedString()
        if let id, let idx = vaultItems.firstIndex(where: { $0.id == id }) {
            vaultItems[idx].title = title
            vaultItems[idx].kind = kind
            vaultItems[idx].ciphertextBase64 = b64
            vaultItems[idx].updatedAt = Date()
        } else {
            vaultItems.insert(EncryptedVaultItem(title: title, kind: kind, ciphertextBase64: b64), at: 0)
        }
    }

    func decryptVaultItem(_ item: EncryptedVaultItem) -> VaultPayload? {
        guard let data = Data(base64Encoded: item.ciphertextBase64),
              let jsonStr = try? CryptoEngine.decryptAESGCM(combined: data, keyData: masterKey()),
              let jsonData = jsonStr.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(VaultPayload.self, from: jsonData)
    }

    func exportPayload() -> Payload {
        Payload(vaultItems: vaultItems, totpAccounts: totpAccounts, palettes: palettes)
    }

    func importPayload(_ payload: Payload) {
        suppressPersist = true
        vaultItems = payload.vaultItems
        totpAccounts = payload.totpAccounts
        palettes = payload.palettes
        suppressPersist = false
        persist()
    }

    private func persist() {
        guard !suppressPersist else { return }
        LocalStore.save(exportPayload(), as: "security", directory: directory)
    }
}
