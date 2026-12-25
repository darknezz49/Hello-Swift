import Foundation
import WidgetKit

nonisolated struct WidgetFeaturedItem: Codable, Sendable {
    let name: String
    let category: String
    let daysOwned: Int
    let dailyCost: Double
    let priceInCNY: Double
}

nonisolated struct GuiWuWidgetSnapshot: Codable, Sendable {
    let updatedAt: Date
    let activeItemCount: Int
    let totalItemCount: Int
    let totalAssetsCNY: Double
    let totalDailyCostCNY: Double
    let totalResaleRecoveredCNY: Double
    let isPrivacyMasked: Bool
    let featuredItem: WidgetFeaturedItem?
    let themePresetRaw: String?

    static let placeholder = GuiWuWidgetSnapshot(
        updatedAt: Date(),
        activeItemCount: 12,
        totalItemCount: 14,
        totalAssetsCNY: 18640.0,
        totalDailyCostCNY: 12.85,
        totalResaleRecoveredCNY: 1200.0,
        isPrivacyMasked: false,
        featuredItem: WidgetFeaturedItem(
            name: "降噪耳机",
            category: "数码",
            daysOwned: 428,
            dailyCost: 4.18,
            priceInCNY: 1790.0
        ),
        themePresetRaw: AppThemePreset.neutral.rawValue
    )
}

nonisolated enum WidgetSnapshotStore {
    static let appGroupID = "group.com.jitianxiang.HelloSwift"
    static let snapshotFilename = "guiwu_widget_snapshot.json"
    private static let defaultsKey = "guiwu_widget_snapshot_data"

    private static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupID)?
            .appendingPathComponent(snapshotFilename)
    }

    @MainActor
    static func update(from items: [GuiWuItem], isPrivacyMasked: Bool) {
        let activeItems = items.filter { !$0.status.isEnded }
        let totalAssets = activeItems.reduce(0.0) { $0 + $1.netCostInCNY }
        let totalDailyCost = activeItems.reduce(0.0) { $0 + $1.dailyCost }
        let totalResale = items.reduce(0.0) { $0 + $1.resalePriceInCNY }

        // Featured item: longest owned active item (or lowest daily cost among active items with >= 7 days)
        let candidate = activeItems
            .sorted { lhs, rhs in
                if lhs.daysOwned != rhs.daysOwned {
                    return lhs.daysOwned > rhs.daysOwned
                }
                return lhs.dailyCost < rhs.dailyCost
            }
            .first ?? items.first

        let featured: WidgetFeaturedItem? = candidate.map { item in
            WidgetFeaturedItem(
                name: item.name,
                category: item.displayCategory,
                daysOwned: item.daysOwned,
                dailyCost: item.dailyCost,
                priceInCNY: item.netCostInCNY
            )
        }

        let snapshot = GuiWuWidgetSnapshot(
            updatedAt: Date(),
            activeItemCount: activeItems.count,
            totalItemCount: items.count,
            totalAssetsCNY: totalAssets,
            totalDailyCostCNY: totalDailyCost,
            totalResaleRecoveredCNY: totalResale,
            isPrivacyMasked: isPrivacyMasked,
            featuredItem: featured,
            themePresetRaw: AppPreferences.shared.themePreset.rawValue
        )

        save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func save(_ snapshot: GuiWuWidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        if let url = sharedFileURL {
            try? data.write(to: url, options: .atomic)
        }
        UserDefaults(suiteName: appGroupID)?.set(data, forKey: defaultsKey)
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }

    static func load() -> GuiWuWidgetSnapshot? {
        if let url = sharedFileURL,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(GuiWuWidgetSnapshot.self, from: data) {
            return decoded
        }
        if let data = UserDefaults(suiteName: appGroupID)?.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(GuiWuWidgetSnapshot.self, from: data) {
            return decoded
        }
        if let data = UserDefaults.standard.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(GuiWuWidgetSnapshot.self, from: data) {
            return decoded
        }
        return nil
    }
}
