import SwiftUI
import WidgetKit

// MARK: - Shared Snapshot Decoding (Mirrors Main App WidgetSnapshotStore)

private struct WidgetFeaturedItem: Codable {
    let name: String
    let category: String
    let daysOwned: Int
    let dailyCost: Double
    let priceInCNY: Double
}

private struct GuiWuWidgetSnapshot: Codable {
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
        themePresetRaw: "neutral"
    )
}

private enum WidgetSnapshotReader {
    private static let appGroupID = "group.com.jitianxiang.HelloSwift"
    private static let snapshotFilename = "guiwu_widget_snapshot.json"
    private static let defaultsKey = "guiwu_widget_snapshot_data"

    static func load() -> GuiWuWidgetSnapshot {
        if let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupID) {
            let fileURL = containerURL.appendingPathComponent(snapshotFilename)
            if let data = try? Data(contentsOf: fileURL),
               let decoded = try? JSONDecoder().decode(GuiWuWidgetSnapshot.self, from: data) {
                return decoded
            }
        }
        if let data = UserDefaults(suiteName: appGroupID)?.data(forKey: defaultsKey),
           let decoded = try? JSONDecoder().decode(GuiWuWidgetSnapshot.self, from: data) {
            return decoded
        }
        return .placeholder
    }
}

// MARK: - Timeline Entry & Provider

private struct GuiWuWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: GuiWuWidgetSnapshot
}

private struct GuiWuWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> GuiWuWidgetEntry {
        GuiWuWidgetEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (GuiWuWidgetEntry) -> Void) {
        completion(GuiWuWidgetEntry(date: Date(), snapshot: WidgetSnapshotReader.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GuiWuWidgetEntry>) -> Void) {
        let entry = GuiWuWidgetEntry(date: Date(), snapshot: WidgetSnapshotReader.load())
        let nextRefresh = Calendar.current.date(byAdding: .hour, value: 4, to: Date()) ?? Date().addingTimeInterval(14400)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

// MARK: - Minimalist Low-Saturation Widget Views

private struct GuiWuWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    let entry: GuiWuWidgetEntry

    private var themeKey: String {
        entry.snapshot.themePresetRaw ?? "neutral"
    }

    private var accentColor: Color {
        let dark = colorScheme == .dark
        switch themeKey {
        case "green":
            return dark ? Color(red: 0.561, green: 0.639, blue: 0.608) : Color(red: 0.361, green: 0.435, blue: 0.408)
        case "blue":
            return dark ? Color(red: 0.549, green: 0.655, blue: 0.745) : Color(red: 0.302, green: 0.400, blue: 0.482)
        case "purple":
            return dark ? Color(red: 0.643, green: 0.588, blue: 0.722) : Color(red: 0.412, green: 0.365, blue: 0.478)
        case "pink":
            return dark ? Color(red: 0.769, green: 0.592, blue: 0.627) : Color(red: 0.557, green: 0.388, blue: 0.420)
        case "orange":
            return dark ? Color(red: 0.800, green: 0.627, blue: 0.525) : Color(red: 0.596, green: 0.420, blue: 0.318)
        case "aqua":
            return dark ? Color(red: 0.514, green: 0.698, blue: 0.698) : Color(red: 0.278, green: 0.451, blue: 0.451)
        case "sand":
            return dark ? Color(red: 0.698, green: 0.631, blue: 0.553) : Color(red: 0.482, green: 0.420, blue: 0.345)
        default: // neutral (Apple native white / black)
            return dark ? Color(red: 0.847, green: 0.847, blue: 0.863) : Color(red: 0.227, green: 0.227, blue: 0.235)
        }
    }

    private var backgroundColors: [Color] {
        let dark = colorScheme == .dark
        switch themeKey {
        case "green":
            return dark
                ? [Color(red: 0.082, green: 0.090, blue: 0.094), Color(red: 0.120, green: 0.145, blue: 0.138)]
                : [Color(red: 0.955, green: 0.950, blue: 0.935), Color(red: 0.905, green: 0.922, blue: 0.912)]
        case "blue":
            return dark
                ? [Color(red: 0.071, green: 0.086, blue: 0.106), Color(red: 0.106, green: 0.138, blue: 0.172)]
                : [Color(red: 0.949, green: 0.961, blue: 0.973), Color(red: 0.898, green: 0.925, blue: 0.949)]
        case "purple":
            return dark
                ? [Color(red: 0.086, green: 0.078, blue: 0.102), Color(red: 0.138, green: 0.122, blue: 0.165)]
                : [Color(red: 0.961, green: 0.953, blue: 0.969), Color(red: 0.922, green: 0.906, blue: 0.945)]
        case "pink":
            return dark
                ? [Color(red: 0.102, green: 0.078, blue: 0.086), Color(red: 0.165, green: 0.122, blue: 0.135)]
                : [Color(red: 0.973, green: 0.953, blue: 0.957), Color(red: 0.945, green: 0.906, blue: 0.914)]
        case "orange":
            return dark
                ? [Color(red: 0.102, green: 0.082, blue: 0.071), Color(red: 0.165, green: 0.129, blue: 0.110)]
                : [Color(red: 0.973, green: 0.957, blue: 0.937), Color(red: 0.945, green: 0.914, blue: 0.886)]
        case "aqua":
            return dark
                ? [Color(red: 0.067, green: 0.094, blue: 0.094), Color(red: 0.102, green: 0.153, blue: 0.153)]
                : [Color(red: 0.941, green: 0.965, blue: 0.961), Color(red: 0.890, green: 0.937, blue: 0.933)]
        case "sand":
            return dark
                ? [Color(red: 0.094, green: 0.086, blue: 0.075), Color(red: 0.149, green: 0.135, blue: 0.118)]
                : [Color(red: 0.965, green: 0.953, blue: 0.929), Color(red: 0.929, green: 0.914, blue: 0.886)]
        default: // neutral
            return dark
                ? [Color.black, Color(red: 0.065, green: 0.067, blue: 0.075)]
                : [Color.white, Color(red: 0.965, green: 0.967, blue: 0.973)]
        }
    }

    private var primaryText: Color {
        colorScheme == .dark
            ? Color(red: 0.918, green: 0.914, blue: 0.902)
            : Color(red: 0.157, green: 0.169, blue: 0.165)
    }

    private var secondaryText: Color {
        colorScheme == .dark
            ? Color(red: 0.635, green: 0.647, blue: 0.643)
            : Color(red: 0.431, green: 0.451, blue: 0.447)
    }

    var body: some View {
        Group {
            switch family {
            case .systemMedium:
                mediumView
            default:
                smallView
            }
        }
        .containerBackground(for: .widget) {
            LinearGradient(
                colors: backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var smallView: some View {
        let s = entry.snapshot
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("归物本")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accentColor)
                Spacer()
                Text("\(s.activeItemCount) 件")
                    .font(.caption2.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(secondaryText)
            }

            Spacer(minLength: 4)

            Text("在役净资产")
                .font(.caption2)
                .foregroundStyle(secondaryText)

            Text(formatCurrency(s.totalAssetsCNY, masked: s.isPrivacyMasked))
                .font(.system(size: 21, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(primaryText)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Divider()
                .opacity(0.25)

            HStack {
                Text("日均")
                    .font(.caption2)
                    .foregroundStyle(secondaryText)
                Spacer()
                Text(formatDaily(s.totalDailyCostCNY, masked: s.isPrivacyMasked))
                    .font(.caption2.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
            }
        }
        .padding(2)
    }

    private var mediumView: some View {
        let s = entry.snapshot
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: "leaf")
                        .font(.caption2)
                        .foregroundStyle(accentColor)
                    Text("归物本")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentColor)
                }

                Spacer(minLength: 2)

                Text("在役净资产 (\(s.activeItemCount) 件)")
                    .font(.caption2)
                    .foregroundStyle(secondaryText)

                Text(formatCurrency(s.totalAssetsCNY, masked: s.isPrivacyMasked))
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(primaryText)
                    .minimumScaleFactor(0.72)
                    .lineLimit(1)

                Text("整体日均 \(formatDaily(s.totalDailyCostCNY, masked: s.isPrivacyMasked))")
                    .font(.caption2.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Rectangle()
                .fill(secondaryText.opacity(0.18))
                .frame(width: 0.5)
                .padding(.vertical, 6)

            VStack(alignment: .leading, spacing: 6) {
                Text("最长陪伴")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(secondaryText)

                if let featured = s.featuredItem {
                    Text(featured.name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(primaryText)
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(featured.daysOwned)")
                            .font(.system(size: 26, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(accentColor)
                        Text("天")
                            .font(.caption)
                            .foregroundStyle(secondaryText)
                    }

                    Text("日均 \(formatDaily(featured.dailyCost, masked: s.isPrivacyMasked))")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(secondaryText)
                        .lineLimit(1)
                } else {
                    Spacer()
                    Text("记录第一件物品")
                        .font(.caption)
                        .foregroundStyle(secondaryText)
                    Spacer()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(2)
    }

    private func formatCurrency(_ value: Double, masked: Bool) -> String {
        if masked { return "¥ ••••" }
        return String(format: "¥ %.2f", value)
    }

    private func formatDaily(_ value: Double, masked: Bool) -> String {
        if masked { return "••••/天" }
        return String(format: "¥%.2f/天", value)
    }
}

// MARK: - Widget & Bundle Definition

struct GuiWuAssetWidget: Widget {
    let kind: String = "GuiWuAssetWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: GuiWuWidgetProvider()) { entry in
            GuiWuWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("归物本资产概览")
        .description("极简展示在役净资产、整体日均成本与最长陪伴好物。")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct GuiWuWidgetBundle: WidgetBundle {
    var body: some Widget {
        GuiWuAssetWidget()
    }
}
