import Foundation
import SwiftUI

@MainActor
final class AppSettings: ObservableObject {
    @Published var themeMode: AppThemeMode { didSet { save() } }
    @Published var accent: AccentPalette { didSet { save() } }
    @Published var hapticsEnabled: Bool {
        didSet {
            UserDefaults.standard.set(hapticsEnabled, forKey: "omnibox.hapticsEnabled")
            save()
        }
    }
    @Published var compactMode: Bool { didSet { save() } }
    @Published var privacyBlurEnabled: Bool { didSet { save() } }
    @Published var pinnedTools: [String] { didSet { save() } }
    @Published var recentTools: [String] { didSet { save() } }
    @Published var currencyCode: String { didSet { save() } }

    struct Payload: Codable {
        var themeMode: AppThemeMode
        var accent: AccentPalette
        var hapticsEnabled: Bool
        var compactMode: Bool
        var privacyBlurEnabled: Bool
        var pinnedTools: [String]
        var recentTools: [String]
        var currencyCode: String
    }

    private var suppress = false

    init() {
        if let saved = LocalStore.load(Payload.self, from: "settings") {
            suppress = true
            themeMode = saved.themeMode
            accent = saved.accent
            hapticsEnabled = saved.hapticsEnabled
            compactMode = saved.compactMode
            privacyBlurEnabled = saved.privacyBlurEnabled
            pinnedTools = saved.pinnedTools
            recentTools = saved.recentTools
            currencyCode = saved.currencyCode
            suppress = false
        } else {
            themeMode = .system
            accent = .indigo
            hapticsEnabled = true
            compactMode = false
            privacyBlurEnabled = true
            pinnedTools = [
                ToolID.notes.rawValue,
                ToolID.tasks.rawValue,
                ToolID.sciCalc.rawValue,
                ToolID.unitConverter.rawValue,
                ToolID.passwordGen.rawValue,
                ToolID.qrStudio.rawValue,
                ToolID.pomodoro.rawValue,
                ToolID.miniGames.rawValue
            ]
            recentTools = []
            currencyCode = "USD"
        }
    }

    var isOLED: Bool { themeMode == .oled }

    func togglePin(_ tool: ToolID) {
        if let idx = pinnedTools.firstIndex(of: tool.rawValue) {
            pinnedTools.remove(at: idx)
        } else {
            pinnedTools.append(tool.rawValue)
        }
    }

    func isPinned(_ tool: ToolID) -> Bool {
        pinnedTools.contains(tool.rawValue)
    }

    func recordRecent(_ tool: ToolID) {
        recentTools.removeAll { $0 == tool.rawValue }
        recentTools.insert(tool.rawValue, at: 0)
        if recentTools.count > 8 {
            recentTools = Array(recentTools.prefix(8))
        }
    }

    func exportPayload() -> Payload {
        Payload(
            themeMode: themeMode, accent: accent, hapticsEnabled: hapticsEnabled,
            compactMode: compactMode, privacyBlurEnabled: privacyBlurEnabled,
            pinnedTools: pinnedTools, recentTools: recentTools, currencyCode: currencyCode
        )
    }

    func importPayload(_ p: Payload) {
        suppress = true
        themeMode = p.themeMode
        accent = p.accent
        hapticsEnabled = p.hapticsEnabled
        compactMode = p.compactMode
        privacyBlurEnabled = p.privacyBlurEnabled
        pinnedTools = p.pinnedTools
        recentTools = p.recentTools
        currencyCode = p.currencyCode
        suppress = false
        save()
    }

    private func save() {
        guard !suppress else { return }
        LocalStore.save(exportPayload(), as: "settings")
    }
}
