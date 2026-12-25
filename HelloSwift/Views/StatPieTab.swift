import Charts
import SwiftUI

enum PieDisplayMode: String, CaseIterable, Hashable {
    case byItem = "按单品"
    case byCategory = "按分类"
}

struct StatPieTab: View {
    let items: [GuiWuItem]
    let isPrivacyMasked: Bool
    let onCategoryClick: (String) -> Void

    @State private var pieMode: PieDisplayMode = .byItem
    @State private var selectedAngle: Double?

    private var slices: [PieSlice] {
        switch pieMode {
        case .byItem:
            return StatCalculations.getPieData(items: items)
        case .byCategory:
            return StatCalculations.getCategoryPieData(items: items)
        }
    }

    private var totalAmount: Double {
        slices.reduce(0.0) { $0 + $1.price }
    }

    private var highlightedSlice: PieSlice? {
        guard let selectedAngle else { return nil }
        var cumulative = 0.0
        for slice in slices {
            cumulative += slice.price
            if selectedAngle <= cumulative {
                return slice
            }
        }
        return nil
    }

    var body: some View {
        ScrollView {
            if items.isEmpty {
                emptyState
            } else {
                VStack(spacing: 16) {
                    GuiWuGlassSegmentedControl(
                        options: PieDisplayMode.allCases,
                        selection: $pieMode,
                        titleProvider: { $0.rawValue }
                    )
                    .frame(maxWidth: 240)

                    donutChartCard
                    legendListCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
        .onChange(of: pieMode) { _, _ in
            selectedAngle = nil
        }
        .onChange(of: selectedAngle) { _, newAngle in
            guard pieMode == .byCategory, let newAngle else { return }
            if let tapped = slice(for: newAngle) {
                onCategoryClick(tapped.name)
                selectedAngle = nil
            }
        }
    }

    // MARK: - Subviews

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.pie")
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

    private var donutChartCard: some View {
        VStack(spacing: 12) {
            Chart(Array(slices.enumerated()), id: \.element.id) { index, slice in
                let sliceColor = colorForSlice(slice: slice, index: index)
                let isHighlighted = highlightedSlice?.id == slice.id

                SectorMark(
                    angle: .value("金额", slice.price),
                    innerRadius: .ratio(0.56),
                    outerRadius: isHighlighted ? .ratio(1.0) : .ratio(0.94),
                    angularInset: 1.5
                )
                .cornerRadius(6)
                .foregroundStyle(sliceColor)
                .annotation(position: .overlay) {
                    if slice.percentage >= 8.0 {
                        Text("\(Int(slice.percentage.rounded()))%")
                            .font(.caption2.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
            }
            .chartAngleSelection(value: $selectedAngle)
            .chartLegend(.hidden)
            .chartBackground { _ in
                VStack(spacing: 4) {
                    if let active = highlightedSlice {
                        Text(active.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(GuiWuTheme.secondaryText)
                            .lineLimit(1)
                            .frame(maxWidth: 110)

                        Text(GuiWuFormat.currency(active.price, masked: isPrivacyMasked))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)

                        Text(String(format: "%.1f%%", active.percentage))
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.accent)
                    } else {
                        Text(pieMode == .byCategory ? "分类总计" : "净值总计")
                            .font(.caption)
                            .foregroundStyle(GuiWuTheme.secondaryText)

                        Text(GuiWuFormat.currency(totalAmount, masked: isPrivacyMasked))
                            .font(.headline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)
                            .frame(maxWidth: 120)
                    }
                }
            }
            .frame(height: 260)

            if pieMode == .byCategory {
                Text("点击饼图区块或下方分类即可查看该分类物品")
                    .font(.caption2)
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private var legendListCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(pieMode == .byCategory ? "分类明细" : "单品占比")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GuiWuTheme.primaryText)
                .padding(.bottom, 4)

            VStack(spacing: 0) {
                ForEach(Array(slices.enumerated()), id: \.element.id) { index, slice in
                    let dotColor = colorForSlice(slice: slice, index: index)

                    Group {
                        if pieMode == .byCategory {
                            Button {
                                onCategoryClick(slice.name)
                            } label: {
                                legendRowContent(slice: slice, color: dotColor, navigable: true)
                            }
                            .buttonStyle(.plain)
                        } else {
                            legendRowContent(slice: slice, color: dotColor, navigable: false)
                        }
                    }

                    if index < slices.count - 1 {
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

    private func legendRowContent(slice: PieSlice, color: Color, navigable: Bool) -> some View {
        HStack(spacing: 10) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)

            Text(slice.name)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(GuiWuFormat.currency(slice.price, masked: isPrivacyMasked))
                .font(.subheadline.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(GuiWuTheme.primaryText)

            Text(String(format: "(%.1f%%)", slice.percentage))
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(GuiWuTheme.secondaryText)
                .frame(minWidth: 54, alignment: .trailing)

            if navigable {
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }

    private func colorForSlice(slice: PieSlice, index: Int) -> Color {
        if pieMode == .byCategory {
            return GuiWuTheme.categoryColor(for: slice.name)
        }
        return GuiWuTheme.chartColor(at: index)
    }

    private func slice(for angleValue: Double) -> PieSlice? {
        var cumulative = 0.0
        for slice in slices {
            cumulative += slice.price
            if angleValue <= cumulative {
                return slice
            }
        }
        return nil
    }
}
