import Charts
import SwiftUI

struct StatTrendTab: View {
    let items: [GuiWuItem]
    let isPrivacyMasked: Bool

    private var trends: [MonthlyTrend] {
        StatCalculations.getMonthlyTrends(items: items)
    }

    private var dailyCostTopItems: [DailyCostItem] {
        Array(StatCalculations.getDailyCostList(items: items).prefix(5))
    }

    private var maxPrice: Double {
        max(trends.map(\.totalPrice).max() ?? 1.0, 1.0)
    }

    private var maxCount: Int {
        max(trends.map(\.itemCount).max() ?? 1, 1)
    }

    private func scaledCountValue(_ count: Int) -> Double {
        (Double(count) / Double(maxCount)) * maxPrice * 0.82
    }

    var body: some View {
        ScrollView {
            if items.isEmpty {
                emptyState
            } else {
                VStack(spacing: 16) {
                    trendChartCard
                    monthlyBreakdownCard

                    if !dailyCostTopItems.isEmpty {
                        dailyCostRankingCard
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
    }

    // MARK: - Subviews

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.bar")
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

    private var trendChartCard: some View {
        let barColor = GuiWuTheme.chartColor(at: 0)
        let lineColor = GuiWuTheme.chartColor(at: 2)

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("月消费与件数趋势")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.primaryText)

                Spacer()

                HStack(spacing: 12) {
                    legendChip(color: barColor, title: "净消费")
                    legendChip(color: lineColor, title: "购入件数")
                }
            }

            Chart {
                ForEach(trends) { trend in
                    BarMark(
                        x: .value("月份", trend.month),
                        y: .value("净消费", trend.totalPrice)
                    )
                    .foregroundStyle(barColor.opacity(0.62))
                    .cornerRadius(7)

                    LineMark(
                        x: .value("月份", trend.month),
                        y: .value("件数趋势", scaledCountValue(trend.itemCount))
                    )
                    .foregroundStyle(lineColor)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("月份", trend.month),
                        y: .value("件数趋势", scaledCountValue(trend.itemCount))
                    )
                    .foregroundStyle(lineColor)
                    .symbolSize(34)
                    .annotation(position: .top, spacing: 4) {
                        Text("\(trend.itemCount)件")
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.secondaryText)
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(GuiWuTheme.hairline)
                    AxisValueLabel {
                        if isPrivacyMasked {
                            Text("••")
                                .font(.caption2)
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                        } else if let amount = value.as(Double.self) {
                            Text(shortCurrency(amount))
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let month = value.as(String.self) {
                            Text(shortMonth(month))
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.secondaryText)
                        }
                    }
                }
            }
            .frame(height: 245)
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private var monthlyBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("月度明细")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GuiWuTheme.primaryText)

            VStack(spacing: 0) {
                ForEach(Array(trends.reversed().enumerated()), id: \.element.id) { index, trend in
                    HStack {
                        Text(trend.month)
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)

                        Spacer()

                        Text("\(trend.itemCount) 件")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.secondaryText)
                            .padding(.trailing, 12)

                        Text(GuiWuFormat.currency(trend.totalPrice, masked: isPrivacyMasked))
                            .font(.subheadline.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)
                            .frame(minWidth: 88, alignment: .trailing)
                    }
                    .padding(.vertical, 10)

                    if index < trends.count - 1 {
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

    private var dailyCostRankingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("日均成本排行")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GuiWuTheme.primaryText)

            VStack(spacing: 0) {
                ForEach(Array(dailyCostTopItems.enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.accent)
                            .frame(width: 22, height: 22)
                            .background(Circle().fill(GuiWuTheme.accentSubtle))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.name)
                                .font(.subheadline)
                                .foregroundStyle(GuiWuTheme.primaryText)
                                .lineLimit(1)
                            Text("已陪伴 \(entry.daysOwned) 天")
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.tertiaryText)
                        }

                        Spacer()

                        Text(GuiWuFormat.dailyCost(entry.dailyCost, masked: isPrivacyMasked))
                            .font(.subheadline.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.accent)
                    }
                    .padding(.vertical, 9)

                    if index < dailyCostTopItems.count - 1 {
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

    private func legendChip(color: Color, title: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(title)
                .font(.caption2)
                .foregroundStyle(GuiWuTheme.secondaryText)
        }
    }

    private func shortMonth(_ month: String) -> String {
        if trends.count > 5, month.count >= 7 {
            return String(month.dropFirst(2))
        }
        return month
    }

    private func shortCurrency(_ value: Double) -> String {
        if value >= 10_000 {
            return String(format: "%.1fw", value / 10_000)
        }
        return String(format: "%.0f", value)
    }
}
