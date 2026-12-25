import AppIntents
import Foundation
import Observation

@Observable
final class DeepLinkRouter {
    static let shared = DeepLinkRouter()

    var pendingOpenAddScreen = false

    private init() {}

    func triggerQuickAdd() {
        pendingOpenAddScreen = true
    }
}

struct OpenAddItemIntent: AppIntent {
    static var title: LocalizedStringResource = "快速添加归物"
    static var description = IntentDescription("立即打开归物本并进入添加新物品页面")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        DeepLinkRouter.shared.triggerQuickAdd()
        return .result()
    }
}

struct AssetSummaryIntent: AppIntent {
    static var title: LocalizedStringResource = "查询归物总资产"
    static var description = IntentDescription("快速播报当前归物本的在役物品总资产与整体日均成本")
    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard let snapshot = WidgetSnapshotStore.load() else {
            return .result(dialog: "归物本暂无物品记录，打开应用添加第一件物品吧。")
        }

        if snapshot.isPrivacyMasked {
            return .result(
                dialog: "归物本当前共记录 \(snapshot.totalItemCount) 件物品（在役 \(snapshot.activeItemCount) 件），已开启隐私模式隐藏具体金额。"
            )
        }

        let assetsText = String(format: "%.2f", snapshot.totalAssetsCNY)
        let dailyText = String(format: "%.2f", snapshot.totalDailyCostCNY)
        return .result(
            dialog: "归物本当前共有 \(snapshot.activeItemCount) 件在役物品，净资产总计 \(assetsText) 元，整体日均成本 \(dailyText) 元每天。"
        )
    }
}

struct GuiWuShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenAddItemIntent(),
            phrases: [
                "用 \(.applicationName) 记一件物品",
                "在 \(.applicationName) 添加新物品",
                "打开 \(.applicationName) 记一笔"
            ],
            shortTitle: "记一件归物",
            systemImageName: "plus.circle"
        )

        AppShortcut(
            intent: AssetSummaryIntent(),
            phrases: [
                "查询 \(.applicationName) 总资产",
                "看看我的 \(.applicationName) 资产"
            ],
            shortTitle: "查询总资产",
            systemImageName: "chart.pie"
        )
    }
}
