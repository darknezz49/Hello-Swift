import Foundation

struct MonthlyTrend: Identifiable {
    let month: String
    let totalPrice: Double
    let itemCount: Int

    var id: String { month }
}

struct PieSlice: Identifiable {
    let id = UUID()
    let name: String
    let price: Double
    let percentage: Double
}

struct DailyCostItem: Identifiable {
    let id = UUID()
    let name: String
    let dailyCost: Double
    let daysOwned: Int
}

enum StatCalculations {
    static func getMonthlyTrends(_ items: [GuiWuItem]) -> [MonthlyTrend] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"

        let grouped = Dictionary(grouping: items) { item in
            formatter.string(from: item.date)
        }

        return grouped
            .map { month, monthItems in
                MonthlyTrend(
                    month: month,
                    totalPrice: monthItems.reduce(0) { $0 + $1.price },
                    itemCount: monthItems.count
                )
            }
            .sorted { $0.month < $1.month }
    }

    static func getPieData(_ items: [GuiWuItem]) -> [PieSlice] {
        let sortedItems = items.sorted { $0.price > $1.price }
        let totalPrice = sortedItems.reduce(0) { $0 + $1.price }
        guard totalPrice > 0 else { return [] }

        let visibleItems: [GuiWuItem]
        let otherItems: [GuiWuItem]
        if sortedItems.count > 8 {
            visibleItems = Array(sortedItems.prefix(8))
            otherItems = Array(sortedItems.dropFirst(8))
        } else {
            visibleItems = sortedItems
            otherItems = []
        }

        var slices = visibleItems.map { item in
            PieSlice(
                name: item.name,
                price: item.price,
                percentage: item.price / totalPrice * 100
            )
        }

        if !otherItems.isEmpty {
            let otherPrice = otherItems.reduce(0) { $0 + $1.price }
            slices.append(
                PieSlice(
                    name: "其他 (\(otherItems.count)件)",
                    price: otherPrice,
                    percentage: otherPrice / totalPrice * 100
                )
            )
        }

        return slices
    }

    static func getDailyCostList(_ items: [GuiWuItem]) -> [DailyCostItem] {
        items
            .map { item in
                let days = daysOwned(for: item)
                let dailyCost = days > 0 ? item.price / Double(days) : item.price
                return DailyCostItem(name: item.name, dailyCost: dailyCost, daysOwned: days)
            }
            .sorted { $0.dailyCost > $1.dailyCost }
    }

    private static func daysOwned(for item: GuiWuItem) -> Int {
        Calendar.current.dateComponents([.day], from: item.date, to: Date()).day ?? 0
    }
}
