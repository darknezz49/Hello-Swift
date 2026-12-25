import Foundation

enum StatTimeRange: String, CaseIterable, Hashable {
    case all = "全部"
    case thisYear = "今年"
    case last12Months = "近 12 个月"
}

struct MonthlyTrend: Identifiable, Hashable {
    var id: String { month }
    let month: String
    let totalPrice: Double
    let itemCount: Int
}

struct PieSlice: Identifiable, Hashable {
    let id: String
    let name: String
    let price: Double
    let percentage: Double

    init(name: String, price: Double, percentage: Double) {
        self.id = name
        self.name = name
        self.price = price
        self.percentage = percentage
    }
}

struct DailyCostItem: Identifiable, Hashable {
    let id: String
    let name: String
    let dailyCost: Double
    let daysOwned: Int
}

enum DustyAlertReason {
    case markedIdle
    case overdueMaintenance(daysOverdue: Int)
    case slowPayback(progressPercent: Int)
    case longTermHighDailyCost

    var badgeText: String {
        switch self {
        case .markedIdle: return "闲置中"
        case .overdueMaintenance: return "逾期维保"
        case .slowPayback(let pct): return "回本 \(pct)%"
        case .longTermHighDailyCost: return "高日耗复盘"
        }
    }

    var detailText: String {
        switch self {
        case .markedIdle: return "已标为闲置，建议重启使用或出二手回血"
        case .overdueMaintenance(let days): return "已超过计划维护周期 \(days) 天"
        case .slowPayback: return "购入满 30 天但回本进度仍不足 25%"
        case .longTermHighDailyCost: return "持有满 90 天且日均较高，可复盘使用频率"
        }
    }

    var priority: Int {
        switch self {
        case .markedIdle: return 0
        case .overdueMaintenance: return 1
        case .slowPayback: return 2
        case .longTermHighDailyCost: return 3
        }
    }
}

struct DustyAlertEntry: Identifiable {
    var id: String { item.id }
    let item: GuiWuItem
    let reason: DustyAlertReason
}

struct AnnualReportSummary {
    let year: Int
    let itemCount: Int
    let totalSpentCNY: Double
    let totalResaleCNY: Double
    let favoriteCategory: String
    let favoriteCategoryCount: Int
    let bestValueItemName: String?
    let bestValueDailyCost: Double?
    let paidBackCount: Int
    let averageDailyCost: Double
}

enum StatCalculations {
    static func filterItems(_ items: [GuiWuItem], by range: StatTimeRange) -> [GuiWuItem] {
        let calendar = Calendar.current
        let now = Date()
        switch range {
        case .all:
            return items
        case .thisYear:
            let currentYear = calendar.component(.year, from: now)
            return items.filter { calendar.component(.year, from: $0.date) == currentYear }
        case .last12Months:
            guard let start = calendar.date(byAdding: .month, value: -12, to: now) else { return items }
            return items.filter { $0.date >= start }
        }
    }

    static func getMonthlyTrends(items: [GuiWuItem]) -> [MonthlyTrend] {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM"

        var grouped: [String: (totalPrice: Double, itemCount: Int)] = [:]
        for item in items {
            let month = formatter.string(from: item.date)
            let existing = grouped[month] ?? (0.0, 0)
            grouped[month] = (existing.totalPrice + item.netCostInCNY, existing.itemCount + 1)
        }

        return grouped.keys.sorted().map { month in
            let entry = grouped[month]!
            return MonthlyTrend(month: month, totalPrice: entry.totalPrice, itemCount: entry.itemCount)
        }
    }

    static func getPieData(items: [GuiWuItem]) -> [PieSlice] {
        let total = items.reduce(0.0) { $0 + $1.netCostInCNY }
        guard total > 0 else { return [] }

        let sorted = items.sorted { $0.netCostInCNY > $1.netCostInCNY }
        let mainItems = sorted.count > 8 ? Array(sorted.prefix(7)) : sorted
        let others = sorted.count > 8 ? Array(sorted.dropFirst(7)) : []

        var result = mainItems.map { item in
            PieSlice(
                name: item.name,
                price: item.netCostInCNY,
                percentage: (item.netCostInCNY / total) * 100.0
            )
        }

        if !others.isEmpty {
            let otherTotal = others.reduce(0.0) { $0 + $1.netCostInCNY }
            result.append(
                PieSlice(
                    name: "其他 (\(others.count)件)",
                    price: otherTotal,
                    percentage: (otherTotal / total) * 100.0
                )
            )
        }

        return result
    }

    static func getCategoryPieData(items: [GuiWuItem]) -> [PieSlice] {
        var categoryTotals: [String: Double] = [:]
        for item in items {
            let cat = item.displayCategory
            categoryTotals[cat, default: 0.0] += item.netCostInCNY
        }

        let grandTotal = categoryTotals.values.reduce(0.0, +)
        guard grandTotal > 0 else { return [] }

        return categoryTotals
            .sorted { $0.value > $1.value }
            .map { category, total in
                PieSlice(
                    name: category,
                    price: total,
                    percentage: (total / grandTotal) * 100.0
                )
            }
    }

    static func getDailyCostList(items: [GuiWuItem]) -> [DailyCostItem] {
        items.map { item in
            DailyCostItem(
                id: item.id,
                name: item.name,
                dailyCost: item.dailyCost,
                daysOwned: item.daysOwned
            )
        }
        .sorted { $0.dailyCost > $1.dailyCost }
    }

    /// Best value items: active or paid-back items sorted by lowest daily cost (tie-break longest days owned).
    static func getBestValueItems(items: [GuiWuItem], limit: Int = 3) -> [GuiWuItem] {
        let candidates = items.filter { $0.status == .active || $0.isPaidBack }
        let pool = candidates.isEmpty ? items : candidates
        return Array(
            pool.sorted { lhs, rhs in
                if lhs.isPaidBack != rhs.isPaidBack {
                    return lhs.isPaidBack && !rhs.isPaidBack
                }
                if abs(lhs.dailyCost - rhs.dailyCost) > 0.01 {
                    return lhs.dailyCost < rhs.dailyCost
                }
                return lhs.daysOwned > rhs.daysOwned
            }
            .prefix(limit)
        )
    }

    /// Dusty alert items:
    /// 1. Explicitly marked as idle (`status == .idle`).
    /// 2. Active items owned >= 30 days (never flagging newly purchased items) that are overdue for maintenance,
    ///    making slow payback progress (< 25% of target), or held >= 90 days with high daily cost (>= ¥10/day).
    static func getDustyAlertItems(items: [GuiWuItem], limit: Int = 3) -> [DustyAlertEntry] {
        var alerts: [DustyAlertEntry] = []

        for item in items where !item.status.isEnded {
            if item.status == .idle {
                alerts.append(DustyAlertEntry(item: item, reason: .markedIdle))
                continue
            }

            // Exclude newly purchased items (< 30 days) so fresh purchases are never flagged as gathering dust
            guard item.daysOwned >= 30 else { continue }

            if let mDays = item.maintenanceDaysRemaining, mDays < 0 {
                alerts.append(DustyAlertEntry(item: item, reason: .overdueMaintenance(daysOverdue: abs(mDays))))
            } else if let progress = item.paybackProgress, progress < 0.25 {
                alerts.append(DustyAlertEntry(item: item, reason: .slowPayback(progressPercent: Int((progress * 100).rounded()))))
            } else if item.daysOwned >= 90 && item.dailyCost >= 10.0 {
                alerts.append(DustyAlertEntry(item: item, reason: .longTermHighDailyCost))
            }
        }

        return Array(
            alerts.sorted { lhs, rhs in
                if lhs.reason.priority != rhs.reason.priority {
                    return lhs.reason.priority < rhs.reason.priority
                }
                return lhs.item.netCostInCNY > rhs.item.netCostInCNY
            }
            .prefix(limit)
        )
    }

    static func availableYears(from items: [GuiWuItem]) -> [Int] {
        let calendar = Calendar.current
        let currentYear = calendar.component(.year, from: Date())
        var years = Set(items.map { calendar.component(.year, from: $0.date) })
        years.insert(currentYear)
        return years.sorted(by: >)
    }

    static func getAnnualReport(items: [GuiWuItem], year: Int) -> AnnualReportSummary {
        let calendar = Calendar.current
        let yearItems = items.filter { calendar.component(.year, from: $0.date) == year }
        let totalSpent = yearItems.reduce(0.0) { $0 + $1.priceInCNY }
        let totalResale = yearItems.reduce(0.0) { $0 + $1.resalePriceInCNY }

        var catCounts: [String: Int] = [:]
        for item in yearItems {
            catCounts[item.displayCategory, default: 0] += 1
        }
        let topCat = catCounts.max { lhs, rhs in
            if lhs.value != rhs.value { return lhs.value < rhs.value }
            return lhs.key > rhs.key
        }

        let best = yearItems.min { $0.dailyCost < $1.dailyCost }
        let paidBack = yearItems.filter(\.isPaidBack).count
        let avgDaily = yearItems.isEmpty
            ? 0.0
            : yearItems.reduce(0.0) { $0 + $1.dailyCost } / Double(yearItems.count)

        return AnnualReportSummary(
            year: year,
            itemCount: yearItems.count,
            totalSpentCNY: totalSpent,
            totalResaleCNY: totalResale,
            favoriteCategory: topCat?.key ?? "暂无",
            favoriteCategoryCount: topCat?.value ?? 0,
            bestValueItemName: best?.name,
            bestValueDailyCost: best?.dailyCost,
            paidBackCount: paidBack,
            averageDailyCost: avgDaily
        )
    }
}
