import SwiftUI

struct PrivacyLockOverlay: View {
    @Bindable var authManager: BiometricAuthManager

    var body: some View {
        ZStack {
            GuiWuBackdrop()

            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(GuiWuTheme.accentSubtle)
                        .frame(width: 78, height: 78)

                    Image(systemName: authManager.biometrySymbolName)
                        .font(.system(size: 32, weight: .light))
                        .foregroundStyle(GuiWuTheme.accent)
                }

                VStack(spacing: 8) {
                    Text("归物本已锁定")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(GuiWuTheme.primaryText)

                    Text("使用 \(authManager.biometryDisplayName) 解锁查看你的物品与资产")
                        .font(.footnote)
                        .foregroundStyle(GuiWuTheme.secondaryText)
                        .multilineTextAlignment(.center)
                }

                if let error = authManager.lastErrorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.destructive)
                }

                Button {
                    Task {
                        await authManager.unlock()
                    }
                } label: {
                    HStack(spacing: 8) {
                        if authManager.isAuthenticating {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: authManager.biometrySymbolName)
                        }
                        Text("立即解锁")
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .tint(GuiWuTheme.accent)
                .disabled(authManager.isAuthenticating)
            }
            .padding(32)
            .frame(maxWidth: 320)
            .guiWuGlassCard(cornerRadius: 28)
        }
        .task {
            await authManager.unlock()
        }
    }
}
