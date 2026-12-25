import Foundation
import Observation
import SwiftUI

enum HomeLayoutMode: String, CaseIterable {
    case list
    case grid
}

enum AppAppearanceMode: String, CaseIterable, Hashable {
    case system = "跟随系统"
    case light = "浅色"
    case dark = "深色"

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

enum AppThemePreset: String, CaseIterable, Identifiable, Codable, Sendable {
    case neutral = "neutral"
    case green = "green"
    case blue = "blue"
    case purple = "purple"
    case pink = "pink"
    case orange = "orange"
    case aqua = "aqua"
    case sand = "sand"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .neutral: return "默认"
        case .green: return "青绿"
        case .blue: return "雾蓝"
        case .purple: return "烟紫"
        case .pink: return "藕粉"
        case .orange: return "暖橙"
        case .aqua: return "水绿"
        case .sand: return "沙褐"
        }
    }
}

@Observable
final class AppPreferences {
    static let shared = AppPreferences()

    private enum Keys {
        static let privacyMode = "guiwu_privacy_mode"
        static let appLock = "guiwu_app_lock_enabled"
        static let homeLayout = "guiwu_home_layout_mode"
        static let iCloudSync = "guiwu_icloud_sync_enabled"
        static let customRates = "guiwu_custom_exchange_rates"
        static let liveRates = "guiwu_live_exchange_rates"
        static let lastRateDateKey = "guiwu_last_rate_date_key"
        static let lastRateUpdatedAt = "guiwu_last_rate_updated_at"
        static let lastRateSource = "guiwu_last_rate_source"
        static let autoUpdateRates = "guiwu_auto_update_rates"
        static let themePreset = "guiwu_theme_preset_v1"
        static let appearanceMode = "guiwu_appearance_mode_v1"
    }

    var themePreset: AppThemePreset {
        didSet { UserDefaults.standard.set(themePreset.rawValue, forKey: Keys.themePreset) }
    }

    var appearanceMode: AppAppearanceMode {
        didSet { UserDefaults.standard.set(appearanceMode.rawValue, forKey: Keys.appearanceMode) }
    }

    var isPrivacyModeEnabled: Bool {
        didSet { UserDefaults.standard.set(isPrivacyModeEnabled, forKey: Keys.privacyMode) }
    }

    var isAppLockEnabled: Bool {
        didSet { UserDefaults.standard.set(isAppLockEnabled, forKey: Keys.appLock) }
    }

    var homeLayoutMode: HomeLayoutMode {
        didSet { UserDefaults.standard.set(homeLayoutMode.rawValue, forKey: Keys.homeLayout) }
    }

    var iCloudSyncEnabled: Bool {
        didSet { UserDefaults.standard.set(iCloudSyncEnabled, forKey: Keys.iCloudSync) }
    }

    var autoUpdateExchangeRates: Bool {
        didSet { UserDefaults.standard.set(autoUpdateExchangeRates, forKey: Keys.autoUpdateRates) }
    }

    /// Manual user-edited exchange rates (takes priority over live rates until reset/refreshed).
    var customRates: [String: Double] {
        didSet {
            if let data = try? JSONEncoder().encode(customRates) {
                UserDefaults.standard.set(data, forKey: Keys.customRates)
            }
        }
    }

    /// Automatically fetched online exchange rates (1 Foreign -> CNY).
    private(set) var liveRates: [String: Double] {
        didSet {
            if let data = try? JSONEncoder().encode(liveRates) {
                UserDefaults.standard.set(data, forKey: Keys.liveRates)
            }
        }
    }

    private(set) var lastRateDateKey: String {
        didSet { UserDefaults.standard.set(lastRateDateKey, forKey: Keys.lastRateDateKey) }
    }

    private(set) var lastRateUpdatedAt: Date? {
        didSet { UserDefaults.standard.set(lastRateUpdatedAt, forKey: Keys.lastRateUpdatedAt) }
    }

    private(set) var lastRateSource: String {
        didSet { UserDefaults.standard.set(lastRateSource, forKey: Keys.lastRateSource) }
    }

    private init() {
        let defaults = UserDefaults.standard
        self.isPrivacyModeEnabled = defaults.bool(forKey: Keys.privacyMode)
        self.isAppLockEnabled = defaults.bool(forKey: Keys.appLock)
        if let rawLayout = defaults.string(forKey: Keys.homeLayout),
           let mode = HomeLayoutMode(rawValue: rawLayout) {
            self.homeLayoutMode = mode
        } else {
            self.homeLayoutMode = .list
        }
        self.iCloudSyncEnabled = defaults.bool(forKey: Keys.iCloudSync)

        if defaults.object(forKey: Keys.autoUpdateRates) == nil {
            self.autoUpdateExchangeRates = true
        } else {
            self.autoUpdateExchangeRates = defaults.bool(forKey: Keys.autoUpdateRates)
        }

        if let data = defaults.data(forKey: Keys.customRates),
           let decoded = try? JSONDecoder().decode([String: Double].self, from: data) {
            self.customRates = decoded
        } else {
            self.customRates = [:]
        }

        if let data = defaults.data(forKey: Keys.liveRates),
           let decoded = try? JSONDecoder().decode([String: Double].self, from: data) {
            self.liveRates = decoded
        } else {
            self.liveRates = [:]
        }

        self.lastRateDateKey = defaults.string(forKey: Keys.lastRateDateKey) ?? ""
        self.lastRateUpdatedAt = defaults.object(forKey: Keys.lastRateUpdatedAt) as? Date
        self.lastRateSource = defaults.string(forKey: Keys.lastRateSource) ?? ""

        if let rawPreset = defaults.string(forKey: Keys.themePreset),
           let preset = AppThemePreset(rawValue: rawPreset) {
            self.themePreset = preset
        } else {
            self.themePreset = .neutral
        }

        if let rawAppearance = defaults.string(forKey: Keys.appearanceMode),
           let mode = AppAppearanceMode(rawValue: rawAppearance) {
            self.appearanceMode = mode
        } else {
            self.appearanceMode = .system
        }
    }

    var needsDailyRateRefresh: Bool {
        guard autoUpdateExchangeRates else { return false }
        let todayKey = GuiWuItem.isoDateString(from: Date())
        return lastRateDateKey != todayKey || liveRates.isEmpty
    }

    var formattedLastRateUpdate: String {
        guard let date = lastRateUpdatedAt else {
            return "尚未联网更新（使用内置参考汇率）"
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let timeStr = formatter.string(from: date)
        if lastRateSource.isEmpty {
            return "上次更新：\(timeStr)"
        }
        return "上次更新：\(timeStr) · \(lastRateSource)"
    }

    func exchangeRate(for currency: GuiWuCurrency) -> Double {
        if currency == .cny { return 1.0 }
        if let manual = customRates[currency.rawValue], manual > 0 {
            return manual
        }
        if let live = liveRates[currency.rawValue], live > 0 {
            return live
        }
        return currency.defaultRateToCNY
    }

    func setExchangeRate(_ rate: Double, for currency: GuiWuCurrency) {
        guard currency != .cny, rate > 0 else { return }
        customRates[currency.rawValue] = rate
    }

    func applyLiveRates(
        _ rates: [String: Double],
        source: String,
        at date: Date = Date(),
        clearManualOverrides: Bool = false
    ) {
        guard !rates.isEmpty else { return }
        var merged = liveRates
        for (code, value) in rates where value > 0 {
            merged[code] = value
        }
        liveRates = merged
        if clearManualOverrides {
            customRates = [:]
        }
        lastRateDateKey = GuiWuItem.isoDateString(from: date)
        lastRateUpdatedAt = date
        lastRateSource = source
    }

    func resetExchangeRates() {
        customRates = [:]
    }
}
