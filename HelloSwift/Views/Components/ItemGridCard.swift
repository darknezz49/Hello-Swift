import SwiftUI

struct ItemGridCard: View {
    let item: GuiWuItem
    var isPrivacyMasked: Bool = false

    var body: some View {
        let categoryColor = GuiWuTheme.categoryColor(for: item.displayCategory)
        let statusColor = GuiWuTheme.statusColor(for: item.status)

        VStack(alignment: .leading, spacing: 10) {
            ZStack(alignment: .topTrailing) {
                if let image = PhotoStorage.loadImage(for: item.imagePath) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 126)
                        .clipped()
                } else {
                    ZStack {
                        categoryColor.opacity(0.12)
                        Image(systemName: GuiWuCategory.symbolName(for: item.displayCategory))
                            .font(.system(size: 30, weight: .ultraLight))
                            .foregroundStyle(categoryColor)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 126)
                }

                if item.status != .active {
                    Text(item.status.title)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .guiWuGlassCapsule(tint: statusColor.opacity(0.16))
                        .padding(8)
                } else if item.isPaidBack {
                    Text("已回本")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(GuiWuTheme.accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .guiWuGlassCapsule(tint: GuiWuTheme.accent.opacity(0.18))
                        .padding(8)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(item.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(GuiWuTheme.primaryText)
                    .lineLimit(1)

                Text(GuiWuFormat.currency(item.netCostInCNY, masked: isPrivacyMasked))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(GuiWuTheme.primaryText)

                HStack {
                    Text("\(item.daysOwned) 天")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(GuiWuTheme.secondaryText)

                    Spacer()

                    Text(GuiWuFormat.dailyCost(item.dailyCost, masked: isPrivacyMasked))
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(GuiWuTheme.accent)
                        .lineLimit(1)
                }

                if let progress = item.paybackProgress {
                    PaybackProgressBar(progress: progress, isPaidBack: item.isPaidBack)
                        .padding(.top, 2)
                }
            }
            .padding(.horizontal, 2)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(item.status.isEnded ? 0.82 : 1.0)
        .guiWuGlassCard(cornerRadius: 20, interactive: true)
    }
}
