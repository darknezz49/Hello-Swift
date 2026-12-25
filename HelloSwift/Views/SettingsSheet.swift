import SwiftData
import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [GuiWuItem]

    @State private var prefs = AppPreferences.shared
    @State private var authManager = BiometricAuthManager.shared
    @State private var showCategoryManager = false
    @State private var rateDrafts: [GuiWuCurrency: String] = [:]
    @State private var isRefreshingRates = false
    @State private var toast: (message: String, isError: Bool)?

    let isICloudActive: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                GuiWuBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        appearanceAndThemeSection
                        privacySection
                        syncSection
                        categorySection
                        currencyRatesSection
                        shortcutsTipSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
                .scrollEdgeEffectStyle(.soft, for: .all)

                if let toast {
                    VStack {
                        GuiWuGlassToast(message: toast.message, isError: toast.isError)
                            .padding(.top, 8)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .navigationTitle("偏好与隐私")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
            .sheet(isPresented: $showCategoryManager) {
                CategoryManagerSheet()
            }
            .onAppear {
                loadRateDrafts()
            }
        }
    }

    // MARK: - Sections

    private var appearanceAndThemeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("外观与主题色")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                Text(prefs.themePreset.displayName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(GuiWuTheme.accent)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(GuiWuTheme.accentSubtle))
            }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4),
                spacing: 12
            ) {
                ForEach(AppThemePreset.allCases) { preset in
                    let isSelected = prefs.themePreset == preset
                    let spec = preset.palette

                    Button {
                        withAnimation(.snappy(duration: 0.28)) {
                            prefs.themePreset = preset
                        }
                        WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                    } label: {
                        VStack(spacing: 6) {
                            ZStack {
                                // Split Light / Dark preview circle
                                HStack(spacing: 0) {
                                    spec.swatchLight
                                    spec.swatchDark
                                }
                                .frame(width: 36, height: 36)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .strokeBorder(GuiWuTheme.hairline, lineWidth: 1)
                                )

                                if isSelected {
                                    Circle()
                                        .strokeBorder(GuiWuTheme.accent, lineWidth: 2.2)
                                        .frame(width: 44, height: 44)
                                }
                            }
                            .frame(width: 46, height: 46)

                            Text(preset.displayName)
                                .font(.caption2.weight(isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? GuiWuTheme.primaryText : GuiWuTheme.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                }
            }

            Rectangle()
                .fill(GuiWuTheme.hairline)
                .frame(height: 0.5)

            VStack(alignment: .leading, spacing: 8) {
                Text("深浅模式")
                    .font(.caption)
                    .foregroundStyle(GuiWuTheme.tertiaryText)

                GuiWuGlassSegmentedControl(
                    options: AppAppearanceMode.allCases,
                    selection: $prefs.appearanceMode,
                    titleProvider: { $0.rawValue }
                )
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("隐私保护")
                .font(.footnote.weight(.medium))
                .foregroundStyle(GuiWuTheme.secondaryText)

            Toggle(isOn: $prefs.isPrivacyModeEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("隐藏所有金额")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("开启后金额将显示为 ¥ ••••，同步生效于小组件与 Siri")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
            .tint(GuiWuTheme.accent)
            .onChange(of: prefs.isPrivacyModeEnabled) { _, newValue in
                WidgetSnapshotStore.update(from: items, isPrivacyMasked: newValue)
            }

            Rectangle()
                .fill(GuiWuTheme.hairline)
                .frame(height: 0.5)

            Toggle(isOn: $prefs.isAppLockEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("\(authManager.biometryDisplayName) 应用锁", systemImage: authManager.biometrySymbolName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("重新打开或从后台切回时自动锁定归物本")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
            .tint(GuiWuTheme.accent)
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var syncSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("iCloud 自动同步")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)
                Spacer()
                Text(isICloudActive ? "CloudKit 已连接" : "本地存储模式")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isICloudActive ? GuiWuTheme.accent : GuiWuTheme.tertiaryText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(isICloudActive ? GuiWuTheme.accentSubtle : GuiWuTheme.hairline))
            }

            Toggle(isOn: $prefs.iCloudSyncEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("启用 iCloud (CloudKit) 同步")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("在 Xcode Signing 中开启 iCloud 能力并重启应用后生效；也可随时在统计页使用跨平台云备份")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
            .tint(GuiWuTheme.accent)
            .onChange(of: prefs.iCloudSyncEnabled) { _, enabled in
                showToast(enabled ? "已开启 iCloud 同步，重启应用后生效" : "已切换为本地模式，重启应用后生效")
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var categorySection: some View {
        Button {
            showCategoryManager = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.grid.2x2")
                    .font(.title3.weight(.light))
                    .foregroundStyle(GuiWuTheme.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text("自定义分类管理")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("新建、重命名、删除分类，自由挑选图标与莫兰迪配色")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }
            .padding(16)
            .guiWuGlassCard(cornerRadius: 22, interactive: true)
        }
        .buttonStyle(.plain)
    }

    private var currencyRatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text("多币种汇率（折合人民币）")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                Button {
                    refreshRatesNow()
                } label: {
                    HStack(spacing: 4) {
                        if isRefreshingRates {
                            ProgressView()
                                .controlSize(.mini)
                        } else {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption2.weight(.semibold))
                        }
                        Text(isRefreshingRates ? "更新中" : "立即更新")
                            .font(.caption.weight(.medium))
                    }
                    .foregroundStyle(GuiWuTheme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .guiWuGlassCapsule(tint: GuiWuTheme.accent.opacity(0.14), interactive: true)
                }
                .buttonStyle(.plain)
                .disabled(isRefreshingRates)
            }

            Text(prefs.formattedLastRateUpdate)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(GuiWuTheme.tertiaryText)

            Toggle(isOn: $prefs.autoUpdateExchangeRates) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("每日自动联网更新汇率")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("新录入外币物品时自动套用最新汇率；已记录物品保持购入时锁定汇率不变")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
            .tint(GuiWuTheme.accent)
            .onChange(of: prefs.autoUpdateExchangeRates) { _, enabled in
                if enabled {
                    Task {
                        if await ExchangeRateService.refreshDailyIfNeeded() {
                            loadRateDrafts()
                        }
                    }
                }
            }

            Rectangle()
                .fill(GuiWuTheme.hairline)
                .frame(height: 0.5)

            VStack(spacing: 0) {
                let foreignCurrencies = GuiWuCurrency.allCases.filter { $0 != .cny }
                ForEach(Array(foreignCurrencies.enumerated()), id: \.element.id) { idx, curr in
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(curr.displayName)
                                .font(.subheadline)
                                .foregroundStyle(GuiWuTheme.primaryText)
                            if prefs.customRates[curr.rawValue] != nil {
                                Text("已手动修改")
                                    .font(.caption2)
                                    .foregroundStyle(GuiWuTheme.warning)
                            }
                        }

                        Spacer()

                        Text("1 \(curr.rawValue) ≈ ¥")
                            .font(.caption)
                            .foregroundStyle(GuiWuTheme.tertiaryText)

                        TextField(
                            String(format: "%.4f", curr.defaultRateToCNY),
                            text: Binding(
                                get: { rateDrafts[curr] ?? String(format: "%.4f", prefs.exchangeRate(for: curr)) },
                                set: { newText in
                                    rateDrafts[curr] = newText
                                    if let value = Double(newText), value > 0 {
                                        prefs.setExchangeRate(value, for: curr)
                                        WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                                    }
                                }
                            )
                        )
                        .font(.subheadline)
                        .monospacedDigit()
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 74)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .guiWuGlassCard(cornerRadius: 10, interactive: true)
                    }
                    .padding(.vertical, 8)

                    if idx < foreignCurrencies.count - 1 {
                        Rectangle()
                            .fill(GuiWuTheme.hairline)
                            .frame(height: 0.5)
                    }
                }
            }

            if !prefs.customRates.isEmpty {
                Button("清除手动修改，恢复自动汇率") {
                    prefs.resetExchangeRates()
                    loadRateDrafts()
                    WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                    showToast("已恢复自动汇率")
                }
                .font(.caption)
                .foregroundStyle(GuiWuTheme.accent)
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var shortcutsTipSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("快捷指令与桌面小组件", systemImage: "sparkles")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(GuiWuTheme.accent)

            Text("可在系统「快捷指令」或锁屏/操作按钮中添加「记一件归物」「查询归物总资产」，也可以在桌面长按添加「归物本」小号/中号液态玻璃小组件。")
                .font(.caption)
                .foregroundStyle(GuiWuTheme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .guiWuGlassCard(cornerRadius: 22, tint: GuiWuTheme.accent.opacity(0.06))
    }

    private func loadRateDrafts() {
        for curr in GuiWuCurrency.allCases where curr != .cny {
            rateDrafts[curr] = String(format: "%.4f", prefs.exchangeRate(for: curr))
        }
    }

    private func refreshRatesNow() {
        guard !isRefreshingRates else { return }
        isRefreshingRates = true
        Task {
            defer { isRefreshingRates = false }
            do {
                let result = try await ExchangeRateService.forceRefresh()
                loadRateDrafts()
                WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                showToast("已更新最新汇率（\(result.source)）")
            } catch {
                showToast(error.localizedDescription, isError: true)
            }
        }
    }

    private func showToast(_ text: String, isError: Bool = false) {
        withAnimation(.snappy(duration: 0.25)) {
            toast = (text, isError)
        }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation(.easeOut(duration: 0.25)) {
                if toast?.message == text {
                    toast = nil
                }
            }
        }
    }
}
