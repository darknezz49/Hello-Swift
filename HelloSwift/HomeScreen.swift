import SwiftUI
import SwiftData

struct HomeScreen: View {
    @Binding var path: NavigationPath
    @Query private var items: [GuiWuItem]
    @Environment(\.modelContext) private var modelContext
    @State private var sortType = SortType.defaultSort

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !items.isEmpty {
                    statsCard
                }

                if items.isEmpty {
                    Text("还没有记录任何物品哦，点击右下角加号添加吧！")
                        .foregroundStyle(.secondary)
                        .padding(.top, 40)
                        .frame(maxWidth: .infinity)
                } else {
                    ForEach(sortedItems) { item in
                        itemCard(item)
                    }
                }
            }
            .padding(16)
        }
        .navigationTitle("我的归物本")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    ForEach(SortType.allCases, id: \.self) { type in
                        Button {
                            sortType = type
                        } label: {
                            if sortType == type {
                                Label(type.title, systemImage: "checkmark")
                            } else {
                                Text(type.title)
                            }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.title3)
                }
            }
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                path.append("add")
            } label: {
                Image(systemName: "plus")
                    .font(.title2.weight(.semibold))
                    .padding(16)
                    .background(.blue)
                    .foregroundColor(.white)
                    .clipShape(Circle())
                    .shadow(radius: 4)
            }
            .padding(20)
        }
    }

    // MARK: - Computed

    private var sortedItems: [GuiWuItem] {
        switch sortType {
        case .defaultSort: items.sorted { $0.createdAt > $1.createdAt }
        case .priceAsc:    items.sorted { $0.price < $1.price }
        case .priceDesc:   items.sorted { $0.price > $1.price }
        case .timeAsc:     items.sorted { $0.date > $1.date }
        case .timeDesc:    items.sorted { $0.date < $1.date }
        }
    }

    private var statsCard: some View {
        let totalAssets = items.reduce(0) { $0 + $1.price }
        let totalDailyCost = items.reduce(0.0) { total, item in
            let days = daysOwned(for: item)
            return total + (days > 0 ? item.price / Double(days) : item.price)
        }

        return VStack(alignment: .leading, spacing: 8) {
            Text("当前总资产")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("¥ \(String(format: "%.2f", totalAssets))")
                .font(.title2.bold())
                .foregroundStyle(.blue)
            Text("整体日均成本：\(String(format: "%.2f", totalDailyCost)) 元/天")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.blue.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Helpers

    private func daysOwned(for item: GuiWuItem) -> Int {
        Calendar.current.dateComponents([.day], from: item.date, to: Date()).day ?? 0
    }

    private func dailyCost(for item: GuiWuItem) -> Double {
        let days = daysOwned(for: item)
        return days > 0 ? item.price / Double(days) : item.price
    }

    private func itemCard(_ item: GuiWuItem) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(item.name)
                .font(.title3.bold())
            Text("购买日期: \(dateFormatter.string(from: item.date))")
            Text("已陪伴: \(daysOwned(for: item)) 天")
            Text("购入价格: \(String(format: "%.0f", item.price)) 元 (日均: \(String(format: "%.2f", dailyCost(for: item))) 元/天)")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        .contextMenu {
            Button {
                path.append(item.id)
            } label: {
                Label("修改", systemImage: "pencil")
            }
            Button(role: .destructive) {
                modelContext.delete(item)
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}
