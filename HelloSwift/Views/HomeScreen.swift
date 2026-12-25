import SwiftData
import SwiftUI

enum AppRoute: Hashable {
    case add
    case edit(String)
    case detail(String)
    case category(String)
}

struct HomeScreen: View {
    @Binding var path: NavigationPath
    let isICloudActive: Bool

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \GuiWuItem.createdAt, order: .reverse) private var items: [GuiWuItem]

    @State private var searchQuery = ""
    @State private var selectedCategory = GuiWuCategory.allFilter
    @State private var selectedStatus: ItemStatus? = nil
    @State private var sortType: SortType = .default
    @State private var itemPendingDelete: GuiWuItem?
    @State private var categoryStore = CategoryStore.shared
    @State private var prefs = AppPreferences.shared
    @State private var showAddCategoryAlert = false
    @State private var showCategoryManager = false
    @State private var showSettingsSheet = false
    @State private var newCategoryName = ""
    @State private var toast: (message: String, isError: Bool)?

    private var activeItems: [GuiWuItem] {
        items.filter { !$0.status.isEnded }
    }

    private var totalAssetsCNY: Double {
        activeItems.reduce(0.0) { $0 + $1.netCostInCNY }
    }

    private var totalDailyCostCNY: Double {
        activeItems.reduce(0.0) { $0 + $1.dailyCost }
    }

    private var totalResaleRecoveredCNY: Double {
        items.reduce(0.0) { $0 + $1.resalePriceInCNY }
    }

    private var displayedItems: [GuiWuItem] {
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)

        let searchFiltered: [GuiWuItem] = if trimmedQuery.isEmpty {
            items
        } else {
            items.filter { $0.name.localizedCaseInsensitiveContains(trimmedQuery) }
        }

        let categoryFiltered: [GuiWuItem] = if selectedCategory == GuiWuCategory.allFilter {
            searchFiltered
        } else {
            searchFiltered.filter { $0.displayCategory == selectedCategory }
        }

        let statusFiltered: [GuiWuItem] = if let selectedStatus {
            categoryFiltered.filter { $0.status == selectedStatus }
        } else {
            categoryFiltered
        }

        switch sortType {
        case .default:
            return statusFiltered.sorted { $0.createdAt > $1.createdAt }
        case .priceAsc:
            return statusFiltered.sorted { $0.netCostInCNY < $1.netCostInCNY }
        case .priceDesc:
            return statusFiltered.sorted { $0.netCostInCNY > $1.netCostInCNY }
        case .timeAsc:
            return statusFiltered.sorted { $0.daysOwned < $1.daysOwned }
        case .timeDesc:
            return statusFiltered.sorted { $0.daysOwned > $1.daysOwned }
        }
    }

    var body: some View {
        ZStack {
            GuiWuBackdrop()

            ScrollView {
                LazyVStack(spacing: 14) {
                    searchBarSection
                    filterControlsSection

                    if !items.isEmpty {
                        assetSummaryCard
                    }

                    if displayedItems.isEmpty {
                        emptyStateCard
                    } else if prefs.homeLayoutMode == .grid {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ],
                            spacing: 12
                        ) {
                            ForEach(displayedItems, id: \.id) { item in
                                itemContainer(for: item) {
                                    ItemGridCard(
                                        item: item,
                                        isPrivacyMasked: prefs.isPrivacyModeEnabled
                                    )
                                }
                            }
                        }
                    } else {
                        ForEach(displayedItems, id: \.id) { item in
                            itemContainer(for: item) {
                                ItemRowCard(
                                    item: item,
                                    isPrivacyMasked: prefs.isPrivacyModeEnabled
                                )
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 96)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollEdgeEffectStyle(.soft, for: .all)

            if let toast {
                VStack {
                    GuiWuGlassToast(message: toast.message, isError: toast.isError)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .navigationTitle("我的归物本")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        prefs.isPrivacyModeEnabled.toggle()
                    }
                    WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                } label: {
                    Image(systemName: prefs.isPrivacyModeEnabled ? "eye.slash" : "eye")
                }
                .accessibilityLabel(prefs.isPrivacyModeEnabled ? "显示金额" : "隐藏金额")

                Button {
                    withAnimation(.snappy(duration: 0.24)) {
                        prefs.homeLayoutMode = prefs.homeLayoutMode == .list ? .grid : .list
                    }
                } label: {
                    Image(systemName: prefs.homeLayoutMode == .list ? "square.grid.2x2" : "rectangle.grid.1x2")
                }
                .accessibilityLabel(prefs.homeLayoutMode == .list ? "切换为画廊网格" : "切换为列表视图")

                Menu {
                    ForEach(SortType.allCases) { type in
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                sortType = type
                            }
                        } label: {
                            HStack {
                                Label(type.title, systemImage: type.symbolName)
                                if sortType == type {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .accessibilityLabel("排序方式")

                Button {
                    showSettingsSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                }
                .accessibilityLabel("偏好与隐私设置")
            }
        }
        .overlay(alignment: .bottomTrailing) {
            GlassEffectContainer {
                Button {
                    path.append(AppRoute.add)
                } label: {
                    Image(systemName: "plus")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                        .frame(width: 56, height: 56)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(GuiWuTheme.accent.opacity(0.24)).interactive(), in: Circle())
                .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
                .accessibilityLabel("添加物品")
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
        }
        .sheet(isPresented: $showCategoryManager) {
            CategoryManagerSheet()
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsSheet(isICloudActive: isICloudActive)
        }
        .alert(
            "确认删除",
            isPresented: Binding(
                get: { itemPendingDelete != nil },
                set: { if !$0 { itemPendingDelete = nil } }
            ),
            presenting: itemPendingDelete
        ) { item in
            Button("删除", role: .destructive) {
                deleteItem(item)
            }
            Button("取消", role: .cancel) {
                itemPendingDelete = nil
            }
        } message: { item in
            Text("确定要删除【\(item.name)】吗？此操作不可恢复。")
        }
        .alert("添加新分类", isPresented: $showAddCategoryAlert) {
            TextField("例如：书籍、运动、咖啡", text: $newCategoryName)
            Button("添加") {
                handleAddCategory()
            }
            Button("取消", role: .cancel) {
                newCategoryName = ""
            }
        } message: {
            Text("输入新分类名称，保存后可在筛选与记录物品时使用。")
        }
    }

    // MARK: - Subviews

    @ViewBuilder
    private func itemContainer<Content: View>(
        for item: GuiWuItem,
        @ViewBuilder content: () -> Content
    ) -> some View {
        Button {
            path.append(AppRoute.detail(item.id))
        } label: {
            content()
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                path.append(AppRoute.detail(item.id))
            } label: {
                Label("查看详情", systemImage: "doc.text.magnifyingglass")
            }

            Button {
                path.append(AppRoute.edit(item.id))
            } label: {
                Label("修改", systemImage: "pencil")
            }

            Divider()

            Button(role: .destructive) {
                itemPendingDelete = item
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }

    private var searchBarSection: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.tertiaryText)

            TextField("搜索物品", text: $searchQuery)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .submitLabel(.search)

            if !searchQuery.isEmpty {
                Button {
                    searchQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("清除搜索")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .guiWuGlassCapsule(interactive: true)
    }

    private var filterControlsSection: some View {
        let categories = categoryStore.selectableCategories(including: items)
        let activeTint: Color = selectedCategory == GuiWuCategory.allFilter
            ? GuiWuTheme.accent
            : GuiWuTheme.categoryColor(for: selectedCategory)

        return GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                // Category Dropdown
                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            selectedCategory = GuiWuCategory.allFilter
                        }
                    } label: {
                        HStack {
                            Label(GuiWuCategory.allFilter, systemImage: GuiWuCategory.symbolName(for: GuiWuCategory.allFilter))
                            if selectedCategory == GuiWuCategory.allFilter {
                                Image(systemName: "checkmark")
                            }
                        }
                    }

                    Divider()

                    ForEach(categories, id: \.self) { category in
                        Button {
                            withAnimation(.snappy(duration: 0.22)) {
                                selectedCategory = category
                            }
                        } label: {
                            HStack {
                                Label(category, systemImage: GuiWuCategory.symbolName(for: category))
                                if selectedCategory == category {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }

                    Divider()

                    Button {
                        newCategoryName = ""
                        showAddCategoryAlert = true
                    } label: {
                        Label("添加新分类…", systemImage: "plus.circle")
                    }

                    Button {
                        showCategoryManager = true
                    } label: {
                        Label("管理分类（改名/图标/配色）", systemImage: "slider.horizontal.3")
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: GuiWuCategory.symbolName(for: selectedCategory))
                            .font(.footnote)
                            .foregroundStyle(activeTint)

                        Text(selectedCategory == GuiWuCategory.allFilter ? "全部分类" : selectedCategory)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(GuiWuTheme.primaryText)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(GuiWuTheme.tertiaryText)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .guiWuGlassCapsule(
                        tint: selectedCategory == GuiWuCategory.allFilter ? nil : activeTint.opacity(0.18),
                        interactive: true
                    )
                }

                // Status Dropdown
                Menu {
                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            selectedStatus = nil
                        }
                    } label: {
                        HStack {
                            Text("全部状态")
                            if selectedStatus == nil {
                                Image(systemName: "checkmark")
                            }
                        }
                    }

                    Divider()

                    ForEach(ItemStatus.allCases) { status in
                        Button {
                            withAnimation(.snappy(duration: 0.2)) {
                                selectedStatus = status
                            }
                        } label: {
                            HStack {
                                Label(status.title, systemImage: status.symbolName)
                                if selectedStatus == status {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    let statusTint = selectedStatus.map { GuiWuTheme.statusColor(for: $0) }
                    HStack(spacing: 5) {
                        Image(systemName: selectedStatus?.symbolName ?? "circle.dotted")
                            .font(.footnote)
                            .foregroundStyle(statusTint ?? GuiWuTheme.secondaryText)
                        Text(selectedStatus?.title ?? "状态")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(GuiWuTheme.primaryText)
                        Image(systemName: "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(GuiWuTheme.tertiaryText)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .guiWuGlassCapsule(
                        tint: statusTint?.opacity(0.16),
                        interactive: true
                    )
                }

                // Quick add category button
                Button {
                    newCategoryName = ""
                    showAddCategoryAlert = true
                } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)
                        .frame(width: 38, height: 38)
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("添加新分类")
            }
        }
    }

    private var assetSummaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text("在役净资产")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                HStack(spacing: 6) {
                    if totalResaleRecoveredCNY > 0 {
                        Text("已回血 \(GuiWuFormat.currency(totalResaleRecoveredCNY, masked: prefs.isPrivacyModeEnabled))")
                            .font(.caption2.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.chartColor(at: 0))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(GuiWuTheme.chartColor(at: 0).opacity(0.14)))
                    }

                    Text("在役 \(activeItems.count)/\(items.count) 件")
                        .font(.caption2.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(GuiWuTheme.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3.5)
                        .background(Capsule().fill(GuiWuTheme.accentSubtle))
                }
            }

            Text(GuiWuFormat.currency(totalAssetsCNY, masked: prefs.isPrivacyModeEnabled))
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(GuiWuTheme.primaryText)

            Rectangle()
                .fill(GuiWuTheme.hairline)
                .frame(height: 1)

            HStack {
                Text("在役整体日均成本")
                    .font(.footnote)
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                Text(GuiWuFormat.dailyCost(totalDailyCostCNY, masked: prefs.isPrivacyModeEnabled))
                    .font(.footnote.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(GuiWuTheme.accent)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .guiWuGlassCard(cornerRadius: 24, tint: GuiWuTheme.accent.opacity(0.08))
    }

    private var emptyStateCard: some View {
        VStack(spacing: 12) {
            Image(systemName: items.isEmpty ? "tray" : "magnifyingglass")
                .font(.system(size: 32, weight: .ultraLight))
                .foregroundStyle(GuiWuTheme.tertiaryText)

            Text(items.isEmpty ? "还没有记录任何物品哦，点击右下角加号添加吧！" : "没有找到匹配的物品")
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 44)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
        .guiWuGlassCard(cornerRadius: 22)
    }

    // MARK: - Actions

    private func deleteItem(_ item: GuiWuItem) {
        ReminderService.removeReminders(for: item.id)
        if !item.imagePath.isEmpty {
            PhotoStorage.deletePhoto(for: item.imagePath)
        }
        modelContext.delete(item)
        itemPendingDelete = nil
    }

    private func handleAddCategory() {
        let result = categoryStore.addCategory(newCategoryName)
        newCategoryName = ""
        switch result {
        case .added(let name):
            showToast("已添加分类「\(name)」")
        case .alreadyExists(let name):
            showToast("分类「\(name)」已存在", isError: true)
        case .invalid(let reason):
            showToast(reason, isError: true)
        }
    }

    private func showToast(_ message: String, isError: Bool = false) {
        withAnimation(.snappy(duration: 0.25)) {
            toast = (message, isError)
        }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation(.easeOut(duration: 0.25)) {
                if toast?.message == message {
                    toast = nil
                }
            }
        }
    }
}
