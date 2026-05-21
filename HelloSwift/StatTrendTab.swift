import Charts
import SwiftUI

struct StatTrendTab: View {
    let items: [GuiWuItem]

    private var trends: [MonthlyTrend] {
        StatCalculations.getMonthlyTrends(items)
    }

    private var dailyCosts: [DailyCostItem] {
        Array(StatCalculations.getDailyCostList(items).prefix(5))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if trends.isEmpty {
                    emptyState
                } else {
                    Chart {
                        ForEach(trends) { trend in
                            BarMark(
                                x: .value("月份", trend.month),
                                y: .value("月金额", trend.totalPrice)
                            )
                            .foregroundStyle(by: .value("类型", "月金额"))
                        }

                        ForEach(trends) { trend in
                            LineMark(
                                x: .value("月份", trend.month),
                                y: .value("购买数量", Double(trend.itemCount))
                            )
                            .foregroundStyle(by: .value("类型", "购买数量"))
                            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                            PointMark(
                                x: .value("月份", trend.month),
                                y: .value("购买数量", Double(trend.itemCount))
                            )
                            .foregroundStyle(by: .value("类型", "购买数量"))
                        }
                    }
                    .chartForegroundStyleScale([
                        "月金额": .blue,
                        "购买数量": .orange
                    ])
                    .frame(height: 280)
                    .padding(.top, 8)

                    monthlyList
                    dailyCostList
                }
            }
            .padding(16)
        }
    }

    private var emptyState: some View {
        Text("还没有可统计的数据")
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 80)
    }

    private var monthlyList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("月度明细")
                .font(.headline)

            ForEach(trends) { trend in
                HStack {
                    Text(trend.month)
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text("\(trend.itemCount) 件")
                        .foregroundStyle(.secondary)
                    Text("¥ \(String(format: "%.2f", trend.totalPrice))")
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
        }
    }

    private var dailyCostList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("日均成本排行")
                .font(.headline)

            ForEach(dailyCosts) { item in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.name)
                            .font(.subheadline.weight(.semibold))
                        Text("已陪伴 \(item.daysOwned) 天")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text("¥ \(String(format: "%.2f", item.dailyCost))/天")
                        .font(.subheadline)
                        .monospacedDigit()
                }
                .padding(12)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
