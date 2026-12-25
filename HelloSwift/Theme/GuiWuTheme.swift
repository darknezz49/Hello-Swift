import SwiftUI
import UIKit

struct ThemePaletteSpec {
    let accentLight: UIColor
    let accentDark: UIColor
    let canvasLight: UIColor
    let canvasDark: UIColor
    let orb1Light: UIColor
    let orb1Dark: UIColor
    let orb2Light: UIColor
    let orb2Dark: UIColor
    let orb3Light: UIColor
    let orb3Dark: UIColor
    let swatchLight: Color
    let swatchDark: Color
}

extension AppThemePreset {
    var palette: ThemePaletteSpec {
        switch self {
        case .neutral:
            // Pure Apple-native crisp white (Light) & pure OLED black (Dark)
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.227, green: 0.227, blue: 0.235, alpha: 1.0),
                accentDark: UIColor(red: 0.847, green: 0.847, blue: 0.863, alpha: 1.0),
                canvasLight: UIColor(red: 1.000, green: 1.000, blue: 1.000, alpha: 1.0),
                canvasDark: UIColor(red: 0.000, green: 0.000, blue: 0.000, alpha: 1.0),
                orb1Light: UIColor(red: 0.898, green: 0.906, blue: 0.918, alpha: 0.42),
                orb1Dark: UIColor(red: 0.165, green: 0.169, blue: 0.180, alpha: 0.42),
                orb2Light: UIColor(red: 0.929, green: 0.929, blue: 0.937, alpha: 0.36),
                orb2Dark: UIColor(red: 0.130, green: 0.133, blue: 0.145, alpha: 0.38),
                orb3Light: UIColor(red: 0.906, green: 0.914, blue: 0.922, alpha: 0.34),
                orb3Dark: UIColor(red: 0.150, green: 0.153, blue: 0.165, alpha: 0.36),
                swatchLight: Color(red: 0.95, green: 0.95, blue: 0.96),
                swatchDark: Color(red: 0.11, green: 0.11, blue: 0.12)
            )

        case .green:
            // Preserves our original low-saturation Slate-Sage / Alabaster theme
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.361, green: 0.435, blue: 0.408, alpha: 1.0),
                accentDark: UIColor(red: 0.561, green: 0.639, blue: 0.608, alpha: 1.0),
                canvasLight: UIColor(red: 0.945, green: 0.941, blue: 0.925, alpha: 1.0),
                canvasDark: UIColor(red: 0.082, green: 0.090, blue: 0.094, alpha: 1.0),
                orb1Light: UIColor(red: 0.722, green: 0.784, blue: 0.753, alpha: 0.45),
                orb1Dark: UIColor(red: 0.251, green: 0.322, blue: 0.298, alpha: 0.38),
                orb2Light: UIColor(red: 0.855, green: 0.827, blue: 0.776, alpha: 0.42),
                orb2Dark: UIColor(red: 0.329, green: 0.298, blue: 0.255, alpha: 0.32),
                orb3Light: UIColor(red: 0.745, green: 0.780, blue: 0.808, alpha: 0.38),
                orb3Dark: UIColor(red: 0.235, green: 0.267, blue: 0.306, alpha: 0.36),
                swatchLight: Color(red: 0.47, green: 0.56, blue: 0.52),
                swatchDark: Color(red: 0.29, green: 0.36, blue: 0.33)
            )

        case .blue:
            // Misty Nordic Slate Blue
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.302, green: 0.400, blue: 0.482, alpha: 1.0),
                accentDark: UIColor(red: 0.549, green: 0.655, blue: 0.745, alpha: 1.0),
                canvasLight: UIColor(red: 0.945, green: 0.957, blue: 0.969, alpha: 1.0),
                canvasDark: UIColor(red: 0.071, green: 0.086, blue: 0.106, alpha: 1.0),
                orb1Light: UIColor(red: 0.718, green: 0.792, blue: 0.859, alpha: 0.46),
                orb1Dark: UIColor(red: 0.208, green: 0.290, blue: 0.376, alpha: 0.40),
                orb2Light: UIColor(red: 0.804, green: 0.835, blue: 0.875, alpha: 0.40),
                orb2Dark: UIColor(red: 0.247, green: 0.290, blue: 0.349, alpha: 0.34),
                orb3Light: UIColor(red: 0.753, green: 0.816, blue: 0.843, alpha: 0.38),
                orb3Dark: UIColor(red: 0.192, green: 0.251, blue: 0.314, alpha: 0.36),
                swatchLight: Color(red: 0.45, green: 0.56, blue: 0.66),
                swatchDark: Color(red: 0.26, green: 0.35, blue: 0.44)
            )

        case .purple:
            // Muted Heather Lavender
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.412, green: 0.365, blue: 0.478, alpha: 1.0),
                accentDark: UIColor(red: 0.643, green: 0.588, blue: 0.722, alpha: 1.0),
                canvasLight: UIColor(red: 0.957, green: 0.949, blue: 0.965, alpha: 1.0),
                canvasDark: UIColor(red: 0.086, green: 0.078, blue: 0.102, alpha: 1.0),
                orb1Light: UIColor(red: 0.796, green: 0.761, blue: 0.851, alpha: 0.45),
                orb1Dark: UIColor(red: 0.298, green: 0.259, blue: 0.365, alpha: 0.40),
                orb2Light: UIColor(red: 0.847, green: 0.808, blue: 0.839, alpha: 0.40),
                orb2Dark: UIColor(red: 0.322, green: 0.267, blue: 0.329, alpha: 0.34),
                orb3Light: UIColor(red: 0.776, green: 0.788, blue: 0.847, alpha: 0.38),
                orb3Dark: UIColor(red: 0.247, green: 0.255, blue: 0.325, alpha: 0.36),
                swatchLight: Color(red: 0.57, green: 0.52, blue: 0.65),
                swatchDark: Color(red: 0.35, green: 0.30, blue: 0.42)
            )

        case .pink:
            // Dusty Rose Quartz
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.557, green: 0.388, blue: 0.420, alpha: 1.0),
                accentDark: UIColor(red: 0.769, green: 0.592, blue: 0.627, alpha: 1.0),
                canvasLight: UIColor(red: 0.969, green: 0.949, blue: 0.953, alpha: 1.0),
                canvasDark: UIColor(red: 0.102, green: 0.078, blue: 0.086, alpha: 1.0),
                orb1Light: UIColor(red: 0.875, green: 0.765, blue: 0.788, alpha: 0.45),
                orb1Dark: UIColor(red: 0.380, green: 0.255, blue: 0.282, alpha: 0.38),
                orb2Light: UIColor(red: 0.882, green: 0.824, blue: 0.796, alpha: 0.40),
                orb2Dark: UIColor(red: 0.349, green: 0.282, blue: 0.263, alpha: 0.32),
                orb3Light: UIColor(red: 0.835, green: 0.776, blue: 0.816, alpha: 0.36),
                orb3Dark: UIColor(red: 0.314, green: 0.247, blue: 0.294, alpha: 0.34),
                swatchLight: Color(red: 0.72, green: 0.54, blue: 0.57),
                swatchDark: Color(red: 0.45, green: 0.31, blue: 0.34)
            )

        case .orange:
            // Soft Apricot Terracotta
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.596, green: 0.420, blue: 0.318, alpha: 1.0),
                accentDark: UIColor(red: 0.800, green: 0.627, blue: 0.525, alpha: 1.0),
                canvasLight: UIColor(red: 0.969, green: 0.953, blue: 0.933, alpha: 1.0),
                canvasDark: UIColor(red: 0.102, green: 0.082, blue: 0.071, alpha: 1.0),
                orb1Light: UIColor(red: 0.886, green: 0.792, blue: 0.722, alpha: 0.46),
                orb1Dark: UIColor(red: 0.392, green: 0.286, blue: 0.220, alpha: 0.38),
                orb2Light: UIColor(red: 0.878, green: 0.835, blue: 0.765, alpha: 0.42),
                orb2Dark: UIColor(red: 0.349, green: 0.302, blue: 0.239, alpha: 0.34),
                orb3Light: UIColor(red: 0.847, green: 0.792, blue: 0.761, alpha: 0.36),
                orb3Dark: UIColor(red: 0.318, green: 0.267, blue: 0.235, alpha: 0.34),
                swatchLight: Color(red: 0.75, green: 0.57, blue: 0.46),
                swatchDark: Color(red: 0.47, green: 0.34, blue: 0.26)
            )

        case .aqua:
            // Mist Seafoam Aqua
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.278, green: 0.451, blue: 0.451, alpha: 1.0),
                accentDark: UIColor(red: 0.514, green: 0.698, blue: 0.698, alpha: 1.0),
                canvasLight: UIColor(red: 0.937, green: 0.961, blue: 0.957, alpha: 1.0),
                canvasDark: UIColor(red: 0.067, green: 0.094, blue: 0.094, alpha: 1.0),
                orb1Light: UIColor(red: 0.694, green: 0.824, blue: 0.820, alpha: 0.46),
                orb1Dark: UIColor(red: 0.192, green: 0.333, blue: 0.333, alpha: 0.40),
                orb2Light: UIColor(red: 0.765, green: 0.843, blue: 0.816, alpha: 0.40),
                orb2Dark: UIColor(red: 0.224, green: 0.322, blue: 0.298, alpha: 0.34),
                orb3Light: UIColor(red: 0.729, green: 0.808, blue: 0.835, alpha: 0.38),
                orb3Dark: UIColor(red: 0.196, green: 0.278, blue: 0.314, alpha: 0.36),
                swatchLight: Color(red: 0.42, green: 0.63, blue: 0.63),
                swatchDark: Color(red: 0.23, green: 0.38, blue: 0.38)
            )

        case .sand:
            // Warm Driftwood Sand
            return ThemePaletteSpec(
                accentLight: UIColor(red: 0.482, green: 0.420, blue: 0.345, alpha: 1.0),
                accentDark: UIColor(red: 0.698, green: 0.631, blue: 0.553, alpha: 1.0),
                canvasLight: UIColor(red: 0.961, green: 0.949, blue: 0.925, alpha: 1.0),
                canvasDark: UIColor(red: 0.094, green: 0.086, blue: 0.075, alpha: 1.0),
                orb1Light: UIColor(red: 0.859, green: 0.820, blue: 0.757, alpha: 0.46),
                orb1Dark: UIColor(red: 0.345, green: 0.302, blue: 0.247, alpha: 0.38),
                orb2Light: UIColor(red: 0.827, green: 0.804, blue: 0.769, alpha: 0.40),
                orb2Dark: UIColor(red: 0.298, green: 0.278, blue: 0.251, alpha: 0.34),
                orb3Light: UIColor(red: 0.800, green: 0.784, blue: 0.757, alpha: 0.36),
                orb3Dark: UIColor(red: 0.271, green: 0.255, blue: 0.231, alpha: 0.34),
                swatchLight: Color(red: 0.66, green: 0.59, blue: 0.50),
                swatchDark: Color(red: 0.39, green: 0.34, blue: 0.28)
            )
        }
    }
}

enum GuiWuTheme {
    // MARK: - Dynamic Theme Palette (Reacts Automatically to AppPreferences.shared.themePreset)

    private static var currentSpec: ThemePaletteSpec {
        AppPreferences.shared.themePreset.palette
    }

    static var accent: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? spec.accentDark : spec.accentLight
        })
    }

    static var accentSubtle: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? spec.accentDark.withAlphaComponent(0.18)
                : spec.accentLight.withAlphaComponent(0.12)
        })
    }

    static var canvasBase: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? spec.canvasDark : spec.canvasLight
        })
    }

    static var orbPrimary: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? spec.orb1Dark : spec.orb1Light
        })
    }

    static var orbSecondary: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? spec.orb2Dark : spec.orb2Light
        })
    }

    static var orbTertiary: Color {
        let spec = currentSpec
        return Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? spec.orb3Dark : spec.orb3Light
        })
    }

    // MARK: - Minimalist Neutral Typography & Semantic Colors

    static let primaryText = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.933, green: 0.933, blue: 0.937, alpha: 1.0)
            : UIColor(red: 0.122, green: 0.125, blue: 0.133, alpha: 1.0)
    })

    static let secondaryText = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.643, green: 0.651, blue: 0.663, alpha: 1.0)
            : UIColor(red: 0.420, green: 0.431, blue: 0.443, alpha: 1.0)
    })

    static let tertiaryText = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.478, green: 0.486, blue: 0.498, alpha: 1.0)
            : UIColor(red: 0.561, green: 0.569, blue: 0.580, alpha: 1.0)
    })

    static let destructive = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.788, green: 0.518, blue: 0.502, alpha: 1.0)
            : UIColor(red: 0.690, green: 0.416, blue: 0.400, alpha: 1.0)
    })

    static let warning = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.780, green: 0.690, blue: 0.545, alpha: 1.0)
            : UIColor(red: 0.678, green: 0.573, blue: 0.420, alpha: 1.0)
    })

    static let hairline = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1.0, alpha: 0.10)
            : UIColor(white: 0.0, alpha: 0.07)
    })

    /// Curated low-saturation Morandi chart palette (11 calm desaturated hues).
    static let chartPalette: [Color] = [
        Color(red: 0.455, green: 0.545, blue: 0.592), // 0 Misty Slate Blue
        Color(red: 0.514, green: 0.604, blue: 0.549), // 1 Soft Sage
        Color(red: 0.722, green: 0.635, blue: 0.525), // 2 Warm Oat Sand
        Color(red: 0.690, green: 0.525, blue: 0.541), // 3 Dusty Rose
        Color(red: 0.584, green: 0.541, blue: 0.624), // 4 Muted Mauve
        Color(red: 0.478, green: 0.596, blue: 0.604), // 5 Seafoam Mineral
        Color(red: 0.698, green: 0.549, blue: 0.486), // 6 Clay Terracotta
        Color(red: 0.545, green: 0.573, blue: 0.592), // 7 Cool Pewter
        Color(red: 0.612, green: 0.569, blue: 0.522), // 8 Driftwood Taupe
        Color(red: 0.584, green: 0.616, blue: 0.506), // 9 Olive Mist
        Color(red: 0.635, green: 0.624, blue: 0.604)  // 10 Warm Stone
    ]

    static func categoryColor(for category: String) -> Color {
        let index = CategoryStore.shared.colorIndex(for: category, paletteCount: chartPalette.count)
        return chartPalette[index]
    }

    static func chartColor(at index: Int) -> Color {
        chartPalette[abs(index) % chartPalette.count]
    }

    static func statusColor(for status: ItemStatus) -> Color {
        switch status {
        case .active: return accent
        case .idle: return warning
        case .sold: return chartPalette[0]
        case .retired: return tertiaryText
        }
    }
}

// MARK: - Ambient Mineral Canvas Backdrop (Adapts to Neutral Apple White/Black & All Theme Presets)

struct GuiWuBackdrop: View {
    private var prefs: AppPreferences { AppPreferences.shared }

    var body: some View {
        let isNeutral = prefs.themePreset == .neutral

        ZStack {
            GuiWuTheme.canvasBase

            GeometryReader { proxy in
                let w = proxy.size.width
                let h = proxy.size.height

                Circle()
                    .fill(GuiWuTheme.orbPrimary)
                    .frame(width: w * 0.95, height: w * 0.95)
                    .blur(radius: isNeutral ? 110 : 90)
                    .offset(x: -w * 0.30, y: -h * 0.10)

                Circle()
                    .fill(GuiWuTheme.orbSecondary)
                    .frame(width: w * 0.85, height: w * 0.85)
                    .blur(radius: isNeutral ? 115 : 95)
                    .offset(x: w * 0.42, y: h * 0.16)

                Circle()
                    .fill(GuiWuTheme.orbTertiary)
                    .frame(width: w * 0.90, height: w * 0.90)
                    .blur(radius: isNeutral ? 120 : 100)
                    .offset(x: -w * 0.12, y: h * 0.62)
            }
            .opacity(isNeutral ? 0.55 : 1.0)
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.35), value: prefs.themePreset)
    }
}

// MARK: - Liquid Glass View Modifiers

extension View {
    func guiWuGlassCard(
        cornerRadius: CGFloat = 22,
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        let baseGlass: Glass = {
            var g = Glass.regular
            if let tint { g = g.tint(tint) }
            if interactive { g = g.interactive() }
            return g
        }()

        return self.glassEffect(
            baseGlass,
            in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        )
    }

    func guiWuGlassCapsule(
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        let baseGlass: Glass = {
            var g = Glass.regular
            if let tint { g = g.tint(tint) }
            if interactive { g = g.interactive() }
            return g
        }()

        return self.glassEffect(baseGlass, in: Capsule())
    }
}

// MARK: - Reusable Liquid Glass Segmented Control

struct GuiWuGlassSegmentedControl<Option: Hashable>: View {
    let options: [Option]
    @Binding var selection: Option
    let titleProvider: (Option) -> String

    @Namespace private var glassNamespace

    var body: some View {
        GlassEffectContainer(spacing: 4) {
            HStack(spacing: 4) {
                ForEach(options, id: \.self) { option in
                    let isSelected = selection == option
                    Button {
                        withAnimation(.snappy(duration: 0.28)) {
                            selection = option
                        }
                    } label: {
                        Text(titleProvider(option))
                            .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? GuiWuTheme.primaryText : GuiWuTheme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .padding(.horizontal, 8)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(
                        isSelected
                            ? .regular.tint(GuiWuTheme.accent.opacity(0.22)).interactive()
                            : .identity,
                        in: Capsule()
                    )
                    .glassEffectID(isSelected ? "selectedSegment" : "segment_\(option.hashValue)", in: glassNamespace)
                }
            }
            .padding(4)
            .glassEffect(.regular, in: Capsule())
        }
    }
}

// MARK: - Minimalist Payback Progress Bar

struct PaybackProgressBar: View {
    let progress: Double
    let isPaidBack: Bool

    var body: some View {
        GeometryReader { proxy in
            let clamped = min(max(progress, 0.0), 1.0)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(GuiWuTheme.hairline)

                Capsule()
                    .fill(isPaidBack ? GuiWuTheme.accent : GuiWuTheme.chartColor(at: 0).opacity(0.75))
                    .frame(width: max(proxy.size.width * clamped, clamped > 0 ? 6 : 0))
            }
        }
        .frame(height: 5)
    }
}

// MARK: - Floating Liquid Glass Toast Banner

struct GuiWuGlassToast: View {
    let message: String
    let isError: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isError ? "exclamationmark.circle" : "checkmark.circle")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(isError ? GuiWuTheme.destructive : GuiWuTheme.accent)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .guiWuGlassCapsule(
            tint: isError ? GuiWuTheme.destructive.opacity(0.14) : GuiWuTheme.accent.opacity(0.12)
        )
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }
}

// MARK: - Formatting Helpers (Privacy-Aware)

enum GuiWuFormat {
    static let maskedCurrency = "¥ ••••"
    static let maskedDaily = "•••• 元/天"

    static func currency(_ value: Double, masked: Bool = false) -> String {
        if masked { return maskedCurrency }
        return String(format: "¥ %.2f", value)
    }

    static func originalCurrency(_ value: Double, currency: GuiWuCurrency, masked: Bool = false) -> String {
        if masked { return "\(currency.symbol) ••••" }
        if currency == .jpy {
            return String(format: "%@ %.0f", currency.symbol, value)
        }
        return String(format: "%@ %.2f", currency.symbol, value)
    }

    static func priceNumber(_ value: Double) -> String {
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.2f", value)
    }

    static func dailyCost(_ value: Double, masked: Bool = false) -> String {
        if masked { return maskedDaily }
        return String(format: "%.2f 元/天", value)
    }
}
