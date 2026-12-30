import SwiftUI

@main
struct OmniBoxApp: App {
    @StateObject private var settings = AppSettings()
    @StateObject private var lockManager = AppLockManager()
    @StateObject private var productivity = ProductivityStore()
    @StateObject private var finance = FinanceStore()
    @StateObject private var security = VaultAndSecurityStore()
    @StateObject private var lifestyle = LifestyleStore()
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPrivacyCover = false

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootTabView()
                    .environmentObject(settings)
                    .environmentObject(lockManager)
                    .environmentObject(productivity)
                    .environmentObject(finance)
                    .environmentObject(security)
                    .environmentObject(lifestyle)
                    .tint(settings.accent.color)
                    .preferredColorScheme(settings.themeMode.colorScheme)

                if lockManager.isLocked {
                    AppLockOverlayView()
                        .environmentObject(lockManager)
                        .environmentObject(settings)
                        .transition(.opacity)
                } else if showPrivacyCover && settings.privacyBlurEnabled {
                    ZStack {
                        Rectangle().fill(.ultraThinMaterial).ignoresSafeArea()
                        VStack(spacing: 10) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(settings.accent.gradient)
                            Text("OmniBox")
                                .font(.title2.weight(.bold))
                        }
                    }
                    .transition(.opacity)
                }
            }
            .onChange(of: scenePhase) { _, phase in
                switch phase {
                case .inactive:
                    showPrivacyCover = true
                case .background:
                    showPrivacyCover = true
                    lockManager.lockIfEnabled()
                case .active:
                    showPrivacyCover = false
                @unknown default:
                    break
                }
            }
        }
    }
}

struct AppLockOverlayView: View {
    @EnvironmentObject private var lockManager: AppLockManager
    @EnvironmentObject private var settings: AppSettings
    @State private var pinInput = ""

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            VStack(spacing: 24) {
                IconBadge(systemName: "lock.shield.fill", colors: [settings.accent.color, settings.accent.secondary], size: 74)
                Text("OmniBox Locked")
                    .font(.title2.weight(.bold))

                SecureField("Enter PIN", text: $pinInput)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.title3.monospacedDigit())
                    .padding()
                    .background(Color(uiColor: .secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                    .frame(maxWidth: 240)

                if let err = lockManager.authError {
                    Text(err).font(.caption).foregroundStyle(.red)
                }

                Button {
                    if !lockManager.verifyPIN(pinInput) {
                        pinInput = ""
                    }
                } label: {
                    Text("Unlock")
                        .fontWeight(.semibold)
                        .frame(maxWidth: 220)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)

                if lockManager.useBiometrics && lockManager.canUseBiometrics {
                    Button {
                        lockManager.unlockWithBiometrics()
                    } label: {
                        Label("Use \(lockManager.biometricTypeName)", systemImage: "faceid")
                    }
                    .padding(.top, 4)
                }
            }
            .padding(24)
        }
        .onAppear {
            if lockManager.useBiometrics && lockManager.canUseBiometrics {
                lockManager.unlockWithBiometrics()
            }
        }
    }
}
