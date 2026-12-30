import Foundation
import LocalAuthentication
import SwiftUI

@MainActor
final class AppLockManager: ObservableObject {
    private static let pinHashKey = "omnibox.lock.pinHash"
    private static let pinSaltKey = "omnibox.lock.pinSalt"
    private static let enabledKey = "omnibox.lock.enabled"
    private static let biometricsKey = "omnibox.lock.biometrics"

    @Published var isLocked: Bool = false
    @Published var isEnabled: Bool {
        didSet { UserDefaults.standard.set(isEnabled, forKey: Self.enabledKey) }
    }
    @Published var useBiometrics: Bool {
        didSet { UserDefaults.standard.set(useBiometrics, forKey: Self.biometricsKey) }
    }
    @Published var authError: String?

    var hasPIN: Bool {
        KeychainHelper.loadString(forKey: Self.pinHashKey) != nil
    }

    var biometricTypeName: String {
        let ctx = LAContext()
        _ = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch ctx.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        default: return "Biometrics"
        }
    }

    var canUseBiometrics: Bool {
        let ctx = LAContext()
        return ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    init() {
        self.isEnabled = UserDefaults.standard.bool(forKey: Self.enabledKey)
        if UserDefaults.standard.object(forKey: Self.biometricsKey) == nil {
            self.useBiometrics = true
        } else {
            self.useBiometrics = UserDefaults.standard.bool(forKey: Self.biometricsKey)
        }
        let isUITesting = ProcessInfo.processInfo.arguments.contains("-UI_TESTING")
        self.isLocked = self.isEnabled && self.hasPIN && !isUITesting
    }

    func setPIN(_ pin: String) {
        let salt = UUID().uuidString
        let hash = CryptoEngine.sha256("\(salt):\(pin)")
        KeychainHelper.saveString(salt, forKey: Self.pinSaltKey)
        KeychainHelper.saveString(hash, forKey: Self.pinHashKey)
        isEnabled = true
        authError = nil
    }

    func clearPIN() {
        KeychainHelper.delete(forKey: Self.pinHashKey)
        KeychainHelper.delete(forKey: Self.pinSaltKey)
        isEnabled = false
        isLocked = false
        authError = nil
    }

    func verifyPIN(_ pin: String) -> Bool {
        guard let salt = KeychainHelper.loadString(forKey: Self.pinSaltKey),
              let expected = KeychainHelper.loadString(forKey: Self.pinHashKey) else {
            return false
        }
        let candidate = CryptoEngine.sha256("\(salt):\(pin)")
        if candidate == expected {
            isLocked = false
            authError = nil
            Haptics.success()
            return true
        } else {
            authError = "Incorrect PIN"
            Haptics.error()
            return false
        }
    }

    func lockIfEnabled() {
        let isUITesting = ProcessInfo.processInfo.arguments.contains("-UI_TESTING")
        if isEnabled && hasPIN && !isUITesting {
            isLocked = true
        }
    }

    func unlockWithBiometrics(reason: String = "Unlock OmniBox") {
        guard useBiometrics else { return }
        let ctx = LAContext()
        var err: NSError?
        guard ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &err) else {
            authError = err?.localizedDescription ?? "Biometrics unavailable"
            return
        }
        ctx.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { [weak self] success, error in
            DispatchQueue.main.async {
                guard let self else { return }
                if success {
                    self.isLocked = false
                    self.authError = nil
                    Haptics.success()
                } else if let error {
                    self.authError = error.localizedDescription
                }
            }
        }
    }
}
