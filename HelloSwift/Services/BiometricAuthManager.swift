import Foundation
import LocalAuthentication
import Observation

@Observable
final class BiometricAuthManager {
    static let shared = BiometricAuthManager()

    var isLocked: Bool = false
    var isAuthenticating: Bool = false
    var lastErrorMessage: String?

    private init() {
        self.isLocked = AppPreferences.shared.isAppLockEnabled
    }

    var biometryDisplayName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        case .none: return "设备密码"
        @unknown default: return "生物识别"
        }
    }

    var biometrySymbolName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.shield"
        @unknown default: return "lock.shield"
        }
    }

    func lockIfEnabled() {
        if AppPreferences.shared.isAppLockEnabled {
            isLocked = true
            lastErrorMessage = nil
        }
    }

    func unlock() async {
        guard !isAuthenticating else { return }
        isAuthenticating = true
        lastErrorMessage = nil
        defer { isAuthenticating = false }

        let context = LAContext()
        context.localizedCancelTitle = "取消"
        var authError: NSError?

        let policy: LAPolicy = context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &authError)
            ? .deviceOwnerAuthentication
            : .deviceOwnerAuthenticationWithBiometrics

        guard context.canEvaluatePolicy(policy, error: &authError) else {
            // If simulator/device has no passcode or biometry configured, let user in cleanly
            isLocked = false
            return
        }

        do {
            let success = try await context.evaluatePolicy(
                policy,
                localizedReason: "验证身份以查看你的归物本资产数据"
            )
            if success {
                isLocked = false
            }
        } catch {
            lastErrorMessage = "验证未通过，请重试"
        }
    }
}
