import Foundation

struct OmniBoxBackup: Codable {
    var version: Int = 1
    var exportedAt: Date = Date()
    var settings: AppSettings.Payload
    var productivity: ProductivityStore.Payload
    var finance: FinanceStore.Payload
    var security: VaultAndSecurityStore.Payload
    var lifestyle: LifestyleStore.Payload
}

enum BackupManager {
    @MainActor
    static func makeBackupData(
        settings: AppSettings,
        productivity: ProductivityStore,
        finance: FinanceStore,
        security: VaultAndSecurityStore,
        lifestyle: LifestyleStore
    ) throws -> Data {
        let backup = OmniBoxBackup(
            settings: settings.exportPayload(),
            productivity: productivity.exportPayload(),
            finance: finance.exportPayload(),
            security: security.exportPayload(),
            lifestyle: lifestyle.exportPayload()
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(backup)
    }

    @MainActor
    static func restore(
        from data: Data,
        settings: AppSettings,
        productivity: ProductivityStore,
        finance: FinanceStore,
        security: VaultAndSecurityStore,
        lifestyle: LifestyleStore
    ) throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let backup = try decoder.decode(OmniBoxBackup.self, from: data)
        settings.importPayload(backup.settings)
        productivity.importPayload(backup.productivity)
        finance.importPayload(backup.finance)
        security.importPayload(backup.security)
        lifestyle.importPayload(backup.lifestyle)
    }
}
