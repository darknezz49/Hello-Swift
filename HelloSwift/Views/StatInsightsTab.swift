import SwiftUI

struct StatInsightsTab: View {
    let allItems: [GuiWuItem]
    let filteredItems: [GuiWuItem]
    let isPrivacyMasked: Bool
    let onItemClick: (GuiWuItem) -> Void

    @State private var selectedYear: Int = Calendar.current.component(.year, from: Date())
    @State private var shareImage: Image?
    @State private var renderedPosterUIImage: UIImage?

    private var years: [Int] {
        StatCalculations.availableYears(from: allItems)
    }

    private var annualReport: AnnualReportSummary {
        StatCalculations.getAnnualReport(items: allItems, year: selectedYear)
    }

    private var bestValueItems: [GuiWuItem] {
        StatCalculations.getBestValueItems(items: filteredItems, limit: 3)
    }

    private var dustyAlertEntries: [DustyAlertEntry] {
        StatCalculations.getDustyAlertItems(items: filteredItems, limit: 3)
    }

    private var upcomingReminders: [(item: GuiWuItem, label: String, isUrgent: Bool)] {
        var alerts: [(item: GuiWuItem, label: String, isUrgent: Bool)] = []
        for item in allItems where !item.status.isEnded {
            if let wDays = item.warrantyDaysRemaining, wDays >= 0, wDays <= 30 {
                alerts.append((item, "质保剩余 \(wDays) 天", wDays <= 7))
            }
            if let mDays = item.maintenanceDaysRemaining, mDays <= 14 {
                let text = mDays <= 0 ? "维保已到期 \(abs(mDays)) 天" : "距维保还有 \(mDays) 天"
                alerts.append((item, text, mDays <= 0))
            }
        }
        return alerts
    }

    var body: some View {
        ScrollView {
            if allItems.isEmpty {
                emptyState
            } else {
                VStack(spacing: 16) {
                    if !bestValueItems.isEmpty {
                        rankingCard(
                            title: "最值好物 Top 3",
                            subtitle: "已回本或日均成本最低的长期陪伴之选",
                            icon: "sparkles",
                            tint: GuiWuTheme.accent,
                            items: bestValueItems,
                            isAlert: false
                        )
                    }

                    dustyAlertCard

                    if !upcomingReminders.isEmpty {
                        remindersCard
                    }

                    annualReportSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
        .onAppear {
            if !years.contains(selectedYear), let first = years.first {
                selectedYear = first
            }
            refreshPosterImage()
        }
        .onChange(of: selectedYear) { _, _ in
            refreshPosterImage()
        }
        .onChange(of: isPrivacyMasked) { _, _ in
            refreshPosterImage()
        }
        .onChange(of: allItems.count) { _, _ in
            refreshPosterImage()
        }
    }

    // MARK: - Subviews

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "lightbulb")
                .font(.system(size: 32, weight: .ultraLight))
                .foregroundStyle(GuiWuTheme.tertiaryText)
            Text("暂无物品数据")
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.secondaryText)
        }
        .padding(.vertical, 52)
        .frame(maxWidth: .infinity)
        .guiWuGlassCard(cornerRadius: 24)
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private func rankingCard(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        items: [GuiWuItem],
        isAlert: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    Button {
                        onItemClick(item)
                    } label: {
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(tint)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(tint.opacity(0.15)))

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(item.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(GuiWuTheme.primaryText)
                                        .lineLimit(1)

                                    if isAlert && item.status == .idle {
                                        Text("闲置")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(GuiWuTheme.warning)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(Capsule().fill(GuiWuTheme.warning.opacity(0.15)))
                                    } else if !isAlert && item.isPaidBack {
                                        Text("已回本")
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(GuiWuTheme.accent)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(Capsule().fill(GuiWuTheme.accentSubtle))
                                    }
                                }

                                Text("陪伴 \(item.daysOwned) 天 · \(item.displayCategory)")
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(GuiWuTheme.tertiaryText)
                            }

                            Spacer(minLength: 8)

                            Text(GuiWuFormat.dailyCost(item.dailyCost, masked: isPrivacyMasked))
                                .font(.subheadline.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(tint)

                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                        }
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if index < items.count - 1 {
                        Rectangle()
                            .fill(GuiWuTheme.hairline)
                            .frame(height: 0.5)
                    }
                }
            }
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24, tint: tint.opacity(0.06))
    }

    private var dustyAlertCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: dustyAlertEntries.isEmpty ? "checkmark.seal" : "exclamationmark.triangle")
                    .foregroundStyle(dustyAlertEntries.isEmpty ? GuiWuTheme.accent : GuiWuTheme.warning)
                VStack(alignment: .leading, spacing: 2) {
                    Text("吃灰预警")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(GuiWuTheme.primaryText)
                    Text("仅统计已闲置，或购入满 30 天仍回本缓慢 / 长期高日耗物品")
                        .font(.caption2)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }

            if dustyAlertEntries.isEmpty {
                HStack(spacing: 8) {
                    Text("暂无吃灰风险 · 新购物品不会误报，现有长持物品状态良好")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.secondaryText)
                    Spacer()
                }
                .padding(.vertical, 6)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(dustyAlertEntries.enumerated()), id: \.element.id) { index, entry in
                        let item = entry.item
                        Button {
                            onItemClick(item)
                        } label: {
                            HStack(spacing: 10) {
                                Text("\(index + 1)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(GuiWuTheme.warning)
                                    .frame(width: 22, height: 22)
                                    .background(Circle().fill(GuiWuTheme.warning.opacity(0.15)))

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(item.name)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(GuiWuTheme.primaryText)
                                            .lineLimit(1)

                                        Text(entry.reason.badgeText)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(GuiWuTheme.warning)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(Capsule().fill(GuiWuTheme.warning.opacity(0.15)))
                                    }

                                    Text(entry.reason.detailText)
                                        .font(.caption2)
                                        .foregroundStyle(GuiWuTheme.tertiaryText)
                                        .lineLimit(1)
                                }

                                Spacer(minLength: 8)

                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(GuiWuFormat.currency(item.netCostInCNY, masked: isPrivacyMasked))
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(GuiWuTheme.warning)
                                    Text("\(item.daysOwned) 天")
                                        .font(.caption2)
                                        .monospacedDigit()
                                        .foregroundStyle(GuiWuTheme.tertiaryText)
                                }

                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(GuiWuTheme.tertiaryText)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if index < dustyAlertEntries.count - 1 {
                            Rectangle()
                                .fill(GuiWuTheme.hairline)
                                .frame(height: 0.5)
                        }
                    }
                }
            }
        }
        .padding(18)
        .guiWuGlassCard(
            cornerRadius: 24,
            tint: (dustyAlertEntries.isEmpty ? GuiWuTheme.accent : GuiWuTheme.warning).opacity(0.06)
        )
    }

    private var remindersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("质保与维保关注", systemImage: "bell")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GuiWuTheme.primaryText)

            VStack(spacing: 0) {
                ForEach(Array(upcomingReminders.enumerated()), id: \.offset) { idx, entry in
                    Button {
                        onItemClick(entry.item)
                    } label: {
                        HStack {
                            Text(entry.item.name)
                                .font(.subheadline)
                                .foregroundStyle(GuiWuTheme.primaryText)
                                .lineLimit(1)

                            Spacer()

                            Text(entry.label)
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(entry.isUrgent ? GuiWuTheme.destructive : GuiWuTheme.warning)
                        }
                        .padding(.vertical, 9)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if idx < upcomingReminders.count - 1 {
                        Rectangle()
                            .fill(GuiWuTheme.hairline)
                            .frame(height: 0.5)
                    }
                }
            }
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private var annualReportSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("年度消费报告", systemImage: "doc.richtext")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.primaryText)

                Spacer()

                Menu {
                    ForEach(years, id: \.self) { yr in
                        Button("\(String(yr)) 年") {
                            selectedYear = yr
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("\(String(selectedYear)) 年")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                    }
                    .foregroundStyle(GuiWuTheme.primaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .guiWuGlassCapsule(interactive: true)
                }
            }

            AnnualReportPosterView(
                report: annualReport,
                isPrivacyMasked: isPrivacyMasked
            )
            .frame(maxWidth: .infinity)
            .shadow(color: .black.opacity(0.06), radius: 14, y: 6)

            if let shareImage {
                ShareLink(
                    item: shareImage,
                    preview: SharePreview("\(selectedYear) 归物本年度消费报告", image: shareImage)
                ) {
                    Label("分享 / 保存年度报告图片", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                }
                .buttonStyle(.glassProminent)
                .tint(GuiWuTheme.accent)
            }
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private func refreshPosterImage() {
        if let uiImage = AnnualReportPosterView.renderImage(report: annualReport, isPrivacyMasked: isPrivacyMasked) {
            renderedPosterUIImage = uiImage
            shareImage = Image(uiImage: uiImage)
        }
    }
}
