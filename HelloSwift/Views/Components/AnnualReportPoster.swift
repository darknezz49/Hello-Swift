import SwiftUI
import UIKit

/// Renders a standalone minimalist low-saturation annual consumption report card suitable for image export & sharing.
struct AnnualReportPosterView: View {
    let report: AnnualReportSummary
    let isPrivacyMasked: Bool
    var themePreset: AppThemePreset = AppPreferences.shared.themePreset

    private var accentColor: Color {
        Color(uiColor: themePreset.palette.accentLight)
    }

    private var posterGradient: [Color] {
        let base = Color(uiColor: themePreset.palette.canvasLight)
        let orb1 = Color(uiColor: themePreset.palette.orb1Light.withAlphaComponent(0.32))
        let orb2 = Color(uiColor: themePreset.palette.orb2Light.withAlphaComponent(0.28))
        return [base, orb1, orb2]
    }

    var body: some View {
        ZStack {
            Color(uiColor: themePreset.palette.canvasLight)

            LinearGradient(
                colors: posterGradient,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("归物本 · 年度消费报告")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(accentColor)
                            .tracking(1.2)
                        Text("\(String(report.year)) 年")
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color(red: 0.122, green: 0.125, blue: 0.133))
                    }

                    Spacer()

                    ZStack {
                        Circle()
                            .fill(accentColor.opacity(0.12))
                        Image(systemName: "leaf")
                            .font(.title3.weight(.light))
                            .foregroundStyle(accentColor)
                    }
                    .frame(width: 44, height: 44)
                }

                // Hero Spend Card
                VStack(alignment: .leading, spacing: 8) {
                    Text("年度购入总额")
                        .font(.caption)
                        .foregroundStyle(Color(red: 0.420, green: 0.431, blue: 0.443))
                    Text(GuiWuFormat.currency(report.totalSpentCNY, masked: isPrivacyMasked))
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color(red: 0.122, green: 0.125, blue: 0.133))

                    HStack(spacing: 12) {
                        Text("共新入 \(report.itemCount) 件")
                        if report.totalResaleCNY > 0 {
                            Text("·")
                            Text("回血 \(GuiWuFormat.currency(report.totalResaleCNY, masked: isPrivacyMasked))")
                        }
                    }
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(accentColor)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.75))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(Color.black.opacity(0.06), lineWidth: 0.8)
                        )
                )

                // Key Metrics Grid
                HStack(spacing: 12) {
                    metricTile(
                        title: "最爱分类",
                        value: report.favoriteCategory,
                        subtitle: report.favoriteCategoryCount > 0 ? "\(report.favoriteCategoryCount) 件" : "暂无记录"
                    )

                    metricTile(
                        title: "单品均日耗",
                        value: GuiWuFormat.dailyCost(report.averageDailyCost, masked: isPrivacyMasked),
                        subtitle: "已回本 \(report.paidBackCount) 件"
                    )
                }

                if let bestName = report.bestValueItemName, let bestCost = report.bestValueDailyCost {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("年度最值单品")
                                .font(.caption2)
                                .foregroundStyle(Color(red: 0.420, green: 0.431, blue: 0.443))
                            Text(bestName)
                                .font(.headline.weight(.medium))
                                .foregroundStyle(Color(red: 0.122, green: 0.125, blue: 0.133))
                                .lineLimit(1)
                        }

                        Spacer()

                        Text(GuiWuFormat.dailyCost(bestCost, masked: isPrivacyMasked))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(accentColor)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(Color.white.opacity(0.70))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color.black.opacity(0.05), lineWidth: 0.6)
                            )
                    )
                }

                HStack {
                    Text("长期主义 · 珍惜每一件陪伴之物")
                        .font(.caption2)
                        .foregroundStyle(Color(red: 0.48, green: 0.49, blue: 0.50))
                    Spacer()
                    Text("GuiWu Ben")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(accentColor)
                }
                .padding(.top, 4)
            }
            .padding(24)
        }
        .frame(width: 360)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private func metricTile(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(Color(red: 0.420, green: 0.431, blue: 0.443))
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color(red: 0.122, green: 0.125, blue: 0.133))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(subtitle)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(accentColor)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.70))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.black.opacity(0.05), lineWidth: 0.6)
                )
        )
    }

    @MainActor
    static func renderImage(report: AnnualReportSummary, isPrivacyMasked: Bool) -> UIImage? {
        let renderer = ImageRenderer(
            content: AnnualReportPosterView(
                report: report,
                isPrivacyMasked: isPrivacyMasked,
                themePreset: AppPreferences.shared.themePreset
            )
        )
        renderer.scale = 3.0
        return renderer.uiImage
    }
}
