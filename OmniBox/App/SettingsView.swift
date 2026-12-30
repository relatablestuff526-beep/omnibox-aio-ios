import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var lockManager: AppLockManager
    @EnvironmentObject private var productivity: ProductivityStore
    @EnvironmentObject private var finance: FinanceStore
    @EnvironmentObject private var security: VaultAndSecurityStore
    @EnvironmentObject private var lifestyle: LifestyleStore

    @State private var showSetPIN = false
    @State private var newPIN = ""
    @State private var confirmPIN = ""
    @State private var pinAlert: String?

    @State private var exportDoc: ExportableFileDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var statusBanner: String?

    var body: some View {
        NavigationStack {
            Form {
                if let statusBanner {
                    Section {
                        Text(statusBanner).font(.subheadline).foregroundStyle(.green)
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $settings.themeMode) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(AccentPalette.allCases) { pal in
                                Button {
                                    settings.accent = pal
                                    Haptics.select()
                                } label: {
                                    ZStack {
                                        Circle().fill(pal.gradient).frame(width: 34, height: 34)
                                        if settings.accent == pal {
                                            Image(systemName: "checkmark")
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(.white)
                                        }
                                    }
                                }
                                .accessibilityLabel(pal.rawValue)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    Toggle("Compact Home Grid (3 columns)", isOn: $settings.compactMode)
                    Toggle("Haptic Feedback", isOn: $settings.hapticsEnabled)
                }

                Section("Privacy & App Lock") {
                    Toggle("App Switcher Privacy Blur", isOn: $settings.privacyBlurEnabled)
                    if lockManager.hasPIN {
                        Toggle("Require PIN on Launch", isOn: $lockManager.isEnabled)
                        Toggle("Allow \(lockManager.biometricTypeName)", isOn: $lockManager.useBiometrics)
                        Button("Change PIN") { showSetPIN = true }
                        Button("Remove PIN & Disable Lock", role: .destructive) {
                            lockManager.clearPIN()
                            statusBanner = "App lock disabled."
                        }
                    } else {
                        Button("Set App Lock PIN") { showSetPIN = true }
                    }
                    NavigationLink("Permissions Center") {
                        PermissionsCenterView()
                    }
                }

                Section("Data & Backup") {
                    Button {
                        do {
                            let data = try BackupManager.makeBackupData(
                                settings: settings, productivity: productivity,
                                finance: finance, security: security, lifestyle: lifestyle
                            )
                            exportDoc = ExportableFileDocument(data: data)
                            showExporter = true
                        } catch {
                            statusBanner = "Backup failed: \(error.localizedDescription)"
                        }
                    } label: {
                        Label("Export Full JSON Backup", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showImporter = true
                    } label: {
                        Label("Restore from JSON Backup", systemImage: "square.and.arrow.down")
                    }
                }

                Section("About OmniBox") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    LabeledContent("Built-in Tools", value: "\(ToolID.allCases.count) tools")
                    LabeledContent("Hubs", value: "\(ToolHub.allCases.count)")
                    LabeledContent("Mini-Games", value: "7 offline games")
                    LabeledContent("Storage", value: "100% Local & Keychain")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showSetPIN) {
                NavigationStack {
                    Form {
                        Section("Choose a 4–8 digit PIN") {
                            SecureField("New PIN", text: $newPIN).keyboardType(.numberPad)
                            SecureField("Confirm PIN", text: $confirmPIN).keyboardType(.numberPad)
                        }
                        if let pinAlert {
                            Text(pinAlert).font(.caption).foregroundStyle(.red)
                        }
                    }
                    .navigationTitle("Set PIN")
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") { showSetPIN = false }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Save") {
                                if newPIN.count < 4 {
                                    pinAlert = "PIN must be at least 4 digits."
                                } else if newPIN != confirmPIN {
                                    pinAlert = "PINs do not match."
                                } else {
                                    lockManager.setPIN(newPIN)
                                    newPIN = ""; confirmPIN = ""; pinAlert = nil
                                    showSetPIN = false
                                    statusBanner = "App lock enabled."
                                }
                            }
                        }
                    }
                }
                .presentationDetents([.medium])
            }
            .fileExporter(
                isPresented: $showExporter,
                document: exportDoc,
                contentType: .json,
                defaultFilename: "OmniBox-Backup.json"
            ) { result in
                if case .success = result { statusBanner = "Backup exported successfully." }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json]
            ) { result in
                switch result {
                case .success(let url):
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let data = try Data(contentsOf: url)
                        try BackupManager.restore(
                            from: data, settings: settings, productivity: productivity,
                            finance: finance, security: security, lifestyle: lifestyle
                        )
                        statusBanner = "Backup restored successfully."
                        Haptics.success()
                    } catch {
                        statusBanner = "Restore failed: \(error.localizedDescription)"
                    }
                case .failure(let err):
                    statusBanner = "Import failed: \(err.localizedDescription)"
                }
            }
        }
    }
}
