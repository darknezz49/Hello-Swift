import SwiftData
import SwiftUI

struct CategoryItemsScreen: View {
    let category: String
    @Binding var path: NavigationPath

    @Query(sort: \GuiWuItem.createdAt, order: .reverse) private var allItems: [GuiWuItem]
    @State private var prefs = AppPreferences.shared

    private var filteredItems: [GuiWuItem] {
        allItems.filter { $0.displayCategory == category }
    }

    private var categoryTotalCNY: Double {
        filteredItems.reduce(0.0) { $0 + $1.netCostInCNY }
    }

    var body: some View {
        let accentColor = GuiWuTheme.categoryColor(for: category)

        ZStack {
            GuiWuBackdrop()

            ScrollView {
                LazyVStack(spacing: 14) {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(accentColor.opacity(0.16))
                            Image(systemName: GuiWuCategory.symbolName(for: category))
                                .font(.title3.weight(.light))
                                .foregroundStyle(accentColor)
                        }
                        .frame(width: 46, height: 46)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(category)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(GuiWuTheme.primaryText)
                            Text("共 \(filteredItems.count) 件物品")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.secondaryText)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 3) {
                            Text("分类净成本")
                                .font(.caption2)
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                            Text(GuiWuFormat.currency(categoryTotalCNY, masked: prefs.isPrivacyModeEnabled))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.primaryText)
                        }
                    }
                    .padding(16)
                    .guiWuGlassCard(cornerRadius: 22, tint: accentColor.opacity(0.08))

                    if filteredItems.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "tray")
                                .font(.title.weight(.ultraLight))
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                            Text("该分类下暂无物品")
                                .font(.subheadline)
                                .foregroundStyle(GuiWuTheme.secondaryText)
                        }
                        .padding(.vertical, 44)
                        .frame(maxWidth: .infinity)
                        .guiWuGlassCard(cornerRadius: 22)
                    } else {
                        ForEach(filteredItems, id: \.id) { item in
                            Button {
                                path.append(AppRoute.detail(item.id))
                            } label: {
                                ItemRowCard(
                                    item: item,
                                    showCategoryBadge: false,
                                    isPrivacyMasked: prefs.isPrivacyModeEnabled
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .scrollEdgeEffectStyle(.soft, for: .all)
        }
        .navigationTitle(category)
        .navigationBarTitleDisplayMode(.inline)
    }
}
