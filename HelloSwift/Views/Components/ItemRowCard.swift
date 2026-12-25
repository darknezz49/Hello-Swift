import SwiftUI

struct ItemRowCard: View {
    let item: GuiWuItem
    var showCategoryBadge: Bool = true
    var isPrivacyMasked: Bool = false

    var body: some View {
        let categoryColor = GuiWuTheme.categoryColor(for: item.displayCategory)
        let statusColor = GuiWuTheme.statusColor(for: item.status)

        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 14) {
                thumbnailView(categoryColor: categoryColor)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(item.name)
                            .font(.headline.weight(.medium))
                            .foregroundStyle(GuiWuTheme.primaryText)
                            .lineLimit(1)

                        Spacer(minLength: 4)

                        VStack(alignment: .trailing, spacing: 1) {
                            Text(GuiWuFormat.currency(item.netCostInCNY, masked: isPrivacyMasked))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.primaryText)

                            if item.currency != .cny && !isPrivacyMasked {
                                Text(GuiWuFormat.originalCurrency(item.price, currency: item.currency))
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(GuiWuTheme.tertiaryText)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Label(item.formattedDate, systemImage: "calendar")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.secondaryText)

                        Text("·")
                            .foregroundStyle(GuiWuTheme.tertiaryText)

                        Text(item.status.isEnded ? "陪伴 \(item.daysOwned) 天" : "已陪伴 \(item.daysOwned) 天")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.secondaryText)
                    }

                    HStack(alignment: .center, spacing: 6) {
                        Text("日均 \(GuiWuFormat.dailyCost(item.dailyCost, masked: isPrivacyMasked))")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.accent)

                        if item.hasLocation {
                            Image(systemName: "mappin.and.ellipse")
                                .font(.caption2)
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                        }

                        Spacer(minLength: 4)

                        if item.status != .active {
                            Text(item.status.title)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(statusColor)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(statusColor.opacity(0.14)))
                        }

                        if item.isPaidBack {
                            Text("已回本")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(GuiWuTheme.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(GuiWuTheme.accentSubtle))
                        }

                        if showCategoryBadge {
                            Text(item.displayCategory)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(categoryColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(categoryColor.opacity(0.14)))
                        }
                    }
                }
            }

            if let progress = item.paybackProgress {
                HStack(spacing: 8) {
                    PaybackProgressBar(progress: progress, isPaidBack: item.isPaidBack)

                    Text(item.isPaidBack ? "回本达成" : "\(Int((progress * 100).rounded()))%")
                        .font(.caption2)
                        .monospacedDigit()
                        .foregroundStyle(item.isPaidBack ? GuiWuTheme.accent : GuiWuTheme.tertiaryText)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(item.status.isEnded ? 0.82 : 1.0)
        .guiWuGlassCard(cornerRadius: 20, interactive: true)
    }

    @ViewBuilder
    private func thumbnailView(categoryColor: Color) -> some View {
        if let image = PhotoStorage.loadImage(for: item.imagePath) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(GuiWuTheme.hairline, lineWidth: 0.5)
                )
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(categoryColor.opacity(0.12))
                Image(systemName: GuiWuCategory.symbolName(for: item.displayCategory))
                    .font(.title3.weight(.light))
                    .foregroundStyle(categoryColor)
            }
            .frame(width: 52, height: 52)
        }
    }
}
