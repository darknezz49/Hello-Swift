import Foundation
import SwiftData

// MARK: - Item Lifecycle Status

enum ItemStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case active = "服役中"
    case idle = "闲置中"
    case sold = "已出二手"
    case retired = "已退役"

    var id: String { rawValue }
    var title: String { rawValue }

    var isEnded: Bool {
        self == .sold || self == .retired
    }

    var symbolName: String {
        switch self {
        case .active: return "checkmark.circle"
        case .idle: return "pause.circle"
        case .sold: return "arrow.uturn.left.circle"
        case .retired: return "archivebox"
        }
    }
}

// MARK: - Multi-Currency Support

enum GuiWuCurrency: String, CaseIterable, Identifiable, Codable, Sendable {
    case cny = "CNY"
    case usd = "USD"
    case jpy = "JPY"
    case eur = "EUR"
    case hkd = "HKD"
    case gbp = "GBP"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .cny: return "¥"
        case .usd: return "$"
        case .jpy: return "JP¥"
        case .eur: return "€"
        case .hkd: return "HK$"
        case .gbp: return "£"
        }
    }

    var displayName: String {
        switch self {
        case .cny: return "人民币 (CNY)"
        case .usd: return "美元 (USD)"
        case .jpy: return "日元 (JPY)"
        case .eur: return "欧元 (EUR)"
        case .hkd: return "港币 (HKD)"
        case .gbp: return "英镑 (GBP)"
        }
    }

    var defaultRateToCNY: Double {
        switch self {
        case .cny: return 1.0
        case .usd: return 6.6887
        case .jpy: return 0.0413
        case .eur: return 7.1503
        case .hkd: return 0.8534
        case .gbp: return 8.5448
        }
    }
}

// MARK: - Default Category Constants

enum GuiWuCategory {
    static let allFilter = "全部"
    static let defaultCategory = "其他"

    static let defaultCategories: [String] = [
        "数码", "服饰", "生活", "美妆", "家电",
        "乐器", "配饰", "园艺", "母婴", "宠物", "其他"
    ]

    static let iconChoices: [String] = [
        "tag", "laptopcomputer", "tshirt", "cup.and.saucer", "sparkles",
        "refrigerator", "guitars", "eyeglasses", "leaf", "stroller",
        "pawprint", "square.grid.2x2", "book", "figure.run", "camera",
        "gamecontroller", "bicycle", "car", "airplane", "music.note",
        "paintbrush", "wrench.and.screwdriver", "suitcase", "gift", "house",
        "watch.analog", "headphones", "bed.double", "bag", "heart"
    ]

    static func defaultSymbolName(for category: String) -> String {
        switch category {
        case allFilter: return "line.3.horizontal.decrease.circle"
        case "数码": return "laptopcomputer"
        case "服饰": return "tshirt"
        case "生活": return "cup.and.saucer"
        case "美妆": return "sparkles"
        case "家电": return "refrigerator"
        case "乐器": return "guitars"
        case "配饰": return "eyeglasses"
        case "园艺": return "leaf"
        case "母婴": return "stroller"
        case "宠物": return "pawprint"
        case "其他": return "square.grid.2x2"
        default: return "tag"
        }
    }

    static func symbolName(for category: String) -> String {
        if category == allFilter {
            return defaultSymbolName(for: allFilter)
        }
        return CategoryStore.shared.symbolName(for: category)
    }
}

// MARK: - SwiftData Item Model (CloudKit-Compatible: all properties have defaults)

@Model
final class GuiWuItem {
    var id: String = UUID().uuidString
    var name: String = ""
    var price: Double = 0.0
    var date: Date = Date()
    var createdAt: Date = Date()
    var category: String = "其他"
    var imagePath: String = ""
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var locationName: String = ""

    // Lifecycle & Resale
    var statusRaw: String = ItemStatus.active.rawValue
    var resalePrice: Double = 0.0
    var retiredDate: Date? = nil

    // Payback Goal
    var targetDailyCost: Double = 0.0

    // Warranty & Consumable / Maintenance Reminders
    var warrantyEndDate: Date? = nil
    var maintenanceIntervalDays: Int = 0
    var lastMaintenanceDate: Date? = nil

    // Multi-currency
    var currencyCode: String = GuiWuCurrency.cny.rawValue
    var exchangeRate: Double = 1.0

    init(
        id: String = UUID().uuidString,
        name: String,
        price: Double,
        date: Date,
        createdAt: Date = Date(),
        category: String = GuiWuCategory.defaultCategory,
        imagePath: String = "",
        latitude: Double = 0.0,
        longitude: Double = 0.0,
        locationName: String = "",
        status: ItemStatus = .active,
        resalePrice: Double = 0.0,
        retiredDate: Date? = nil,
        targetDailyCost: Double = 0.0,
        warrantyEndDate: Date? = nil,
        maintenanceIntervalDays: Int = 0,
        lastMaintenanceDate: Date? = nil,
        currencyCode: String = GuiWuCurrency.cny.rawValue,
        exchangeRate: Double = 1.0
    ) {
        self.id = id
        self.name = name
        self.price = price
        self.date = date
        self.createdAt = createdAt
        self.category = category.isEmpty ? GuiWuCategory.defaultCategory : category
        self.imagePath = imagePath
        self.latitude = latitude
        self.longitude = longitude
        self.locationName = locationName
        self.statusRaw = status.rawValue
        self.resalePrice = resalePrice
        self.retiredDate = retiredDate
        self.targetDailyCost = targetDailyCost
        self.warrantyEndDate = warrantyEndDate
        self.maintenanceIntervalDays = maintenanceIntervalDays
        self.lastMaintenanceDate = lastMaintenanceDate
        self.currencyCode = currencyCode
        self.exchangeRate = exchangeRate > 0 ? exchangeRate : 1.0
    }

    // MARK: - Computed Properties

    var status: ItemStatus {
        get { ItemStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var currency: GuiWuCurrency {
        GuiWuCurrency(rawValue: currencyCode) ?? .cny
    }

    /// Uses the fixed exchange rate locked on the item at purchase time.
    var effectiveExchangeRate: Double {
        if currency == .cny { return 1.0 }
        return exchangeRate > 0 ? exchangeRate : currency.defaultRateToCNY
    }

    /// Purchase price converted to CNY.
    var priceInCNY: Double {
        price * effectiveExchangeRate
    }

    /// Resale recovered amount converted to CNY (only counted when sold).
    var resalePriceInCNY: Double {
        status == .sold ? max(resalePrice, 0) * effectiveExchangeRate : 0.0
    }

    /// Net cost in CNY after subtracting resale recovery.
    var netCostInCNY: Double {
        max(priceInCNY - resalePriceInCNY, 0.0)
    }

    var displayCategory: String {
        category.isEmpty ? GuiWuCategory.defaultCategory : category
    }

    /// Ownership days; freezes at `retiredDate` if the item is sold or retired.
    var daysOwned: Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let endReference = (status.isEnded ? (retiredDate ?? Date()) : Date())
        let end = calendar.startOfDay(for: endReference)
        return max(calendar.dateComponents([.day], from: start, to: end).day ?? 0, 0)
    }

    /// Daily cost in CNY based on net cost and ownership days.
    var dailyCost: Double {
        let days = daysOwned
        return days > 0 ? netCostInCNY / Double(days) : netCostInCNY
    }

    /// Payback progress (0.0...1.0) when `targetDailyCost > 0`.
    var paybackProgress: Double? {
        guard targetDailyCost > 0 else { return nil }
        if netCostInCNY <= 0 { return 1.0 }
        if dailyCost <= targetDailyCost { return 1.0 }
        return min(max(targetDailyCost / max(dailyCost, 0.0001), 0.0), 1.0)
    }

    var isPaidBack: Bool {
        guard let progress = paybackProgress else { return false }
        return progress >= 1.0
    }

    var remainingDaysToPayback: Int? {
        guard targetDailyCost > 0, !isPaidBack else { return nil }
        let totalNeededDays = Int(ceil(netCostInCNY / targetDailyCost))
        return max(totalNeededDays - daysOwned, 1)
    }

    var warrantyDaysRemaining: Int? {
        guard let warrantyEndDate else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let end = calendar.startOfDay(for: warrantyEndDate)
        return calendar.dateComponents([.day], from: today, to: end).day
    }

    var nextMaintenanceDate: Date? {
        guard maintenanceIntervalDays > 0 else { return nil }
        let baseDate = lastMaintenanceDate ?? date
        return Calendar.current.date(byAdding: .day, value: maintenanceIntervalDays, to: baseDate)
    }

    var maintenanceDaysRemaining: Int? {
        guard let nextDate = nextMaintenanceDate else { return nil }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let target = calendar.startOfDay(for: nextDate)
        return calendar.dateComponents([.day], from: today, to: target).day
    }

    var formattedDate: String {
        Self.isoDateString(from: date)
    }

    var hasLocation: Bool {
        !locationName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var hasValidCoordinates: Bool {
        latitude != 0.0 || longitude != 0.0
    }

    static func isoDateString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func date(fromISO string: String) -> Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: string)
    }
}
