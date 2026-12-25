import SwiftData
import SwiftUI
import UniformTypeIdentifiers

enum StatTabPage: Int, CaseIterable, Hashable {
    case trend = 0
    case pie = 1
    case insights = 2

    var title: String {
        switch self {
        case .trend: return "月消费趋势"
        case .pie: return "价格占比"
        case .insights: return "洞察复盘"
        }
    }
}

struct StatScreen: View {
    @Binding var path: NavigationPath

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \GuiWuItem.createdAt, order: .reverse) private var items: [GuiWuItem]

    @State private var selectedTab: StatTabPage = .trend
    @State private var timeRange: StatTimeRange = .all
    @State private var prefs = AppPreferences.shared
    @State private var isExporting = false
    @State private var isImporting = false
    @State private var exportDocument = GuiWuCSVDocument()
    @State private var isCloudBusy = false
    @State private var toast: (message: String, isError: Bool)?

    private var rangeFilteredItems: [GuiWuItem] {
        StatCalculations.filterItems(items, by: timeRange)
    }

    var body: some View {
        ZStack {
            GuiWuBackdrop()

            VStack(spacing: 10) {
                // Liquid Glass 3-Segment Tab Switcher
                GuiWuGlassSegmentedControl(
                    options: StatTabPage.allCases,
                    selection: $selectedTab,
                    titleProvider: { $0.title }
                )
                .padding(.horizontal, 16)
                .padding(.top, 4)

                // Time Range Filter + Data Actions Row
                timeRangeRow
                    .padding(.horizontal, 16)

                dataActionsBar
                    .padding(.horizontal, 16)

                // Horizontal swipeable pager synced with segmented control
                TabView(selection: $selectedTab) {
                    StatTrendTab(
                        items: rangeFilteredItems,
                        isPrivacyMasked: prefs.isPrivacyModeEnabled
                    )
                    .tag(StatTabPage.trend)

                    StatPieTab(
                        items: rangeFilteredItems,
                        isPrivacyMasked: prefs.isPrivacyModeEnabled
                    ) { category in
                        path.append(AppRoute.category(category))
                    }
                    .tag(StatTabPage.pie)

                    StatInsightsTab(
                        allItems: items,
                        filteredItems: rangeFilteredItems,
                        isPrivacyMasked: prefs.isPrivacyModeEnabled
                    ) { item in
                        path.append(AppRoute.detail(item.id))
                    }
                    .tag(StatTabPage.insights)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }

            if let toast {
                VStack {
                    GuiWuGlassToast(message: toast.message, isError: toast.isError)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .navigationTitle("统计")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        prefs.isPrivacyModeEnabled.toggle()
                    }
                    WidgetSnapshotStore.update(from: items, isPrivacyMasked: prefs.isPrivacyModeEnabled)
                } label: {
                    Image(systemName: prefs.isPrivacyModeEnabled ? "eye.slash" : "eye")
                }
                .accessibilityLabel(prefs.isPrivacyModeEnabled ? "显示金额" : "隐藏金额")
            }
        }
        .fileExporter(
            isPresented: $isExporting,
            document: exportDocument,
            contentType: .commaSeparatedText,
            defaultFilename: GuiWuCSV.defaultFilename()
        ) { result in
            switch result {
            case .success:
                showToast("导出成功")
            case .failure(let error):
                showToast("导出失败: \(error.localizedDescription)", isError: true)
            }
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.commaSeparatedText, .plainText],
            allowsMultipleSelection: false
        ) { result in
            handleCSVImport(result: result)
        }
    }

    // MARK: - Subviews

    private var timeRangeRow: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(StatTimeRange.allCases, id: \.self) { range in
                    let isSelected = timeRange == range
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            timeRange = range
                        }
                    } label: {
                        Text(range.rawValue)
                            .font(.caption.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? GuiWuTheme.primaryText : GuiWuTheme.secondaryText)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(
                        isSelected
                            ? .regular.tint(GuiWuTheme.accent.opacity(0.24)).interactive()
                            : .regular.interactive(),
                        in: Capsule()
                    )
                }

                Spacer()

                Text("共 \(rangeFilteredItems.count) 件")
                    .font(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }
        }
    }

    private var dataActionsBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                actionPill(title: "导入", icon: "square.and.arrow.down") {
                    isImporting = true
                }

                actionPill(title: "导出", icon: "square.and.arrow.up") {
                    exportDocument = GuiWuCSVDocument(content: GuiWuCSV.build(from: items))
                    isExporting = true
                }

                actionPill(title: "云备份", icon: "icloud.and.arrow.up", disabled: isCloudBusy) {
                    performCloudBackup()
                }

                actionPill(title: "云恢复", icon: "icloud.and.arrow.down", disabled: isCloudBusy) {
                    performCloudRestore()
                }
            }
        }
    }

    private func actionPill(
        title: String,
        icon: String,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if disabled && isCloudBusy {
                    ProgressView()
                        .controlSize(.mini)
                } else {
                    Image(systemName: icon)
                        .font(.caption.weight(.medium))
                }
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(GuiWuTheme.primaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
        .disabled(disabled)
        .opacity(disabled ? 0.65 : 1.0)
    }

    // MARK: - Import / Cloud Sync Actions

    private func handleCSVImport(result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let accessed = url.startAccessingSecurityScopedResource()
            defer {
                if accessed { url.stopAccessingSecurityScopedResource() }
            }

            do {
                let data = try Data(contentsOf: url)
                guard let content = String(data: data, encoding: .utf8) else {
                    showToast("导入失败: 无法解析 UTF-8 文件", isError: true)
                    return
                }
                let imported = GuiWuCSV.parse(content)
                if imported.isEmpty {
                    showToast("未识别到有效数据", isError: true)
                } else {
                    for item in imported {
                        modelContext.insert(item)
                    }
                    showToast("成功导入 \(imported.count) 件物品")
                }
            } catch {
                showToast("导入失败: \(error.localizedDescription)", isError: true)
            }

        case .failure(let error):
            showToast("导入失败: \(error.localizedDescription)", isError: true)
        }
    }

    private func performCloudBackup() {
        guard !items.isEmpty else {
            showToast("暂无物品可备份", isError: true)
            return
        }

        let records = items.map { CloudGuiWuRecord(from: $0) }
        isCloudBusy = true

        Task {
            defer { isCloudBusy = false }
            do {
                let sync = FirestoreSync()
                try await sync.backupAllItems(records)
                showToast("云端备份成功 (\(records.count) 件)")
            } catch {
                showToast("备份失败: \(error.localizedDescription)", isError: true)
            }
        }
    }

    private func performCloudRestore() {
        isCloudBusy = true

        Task {
            defer { isCloudBusy = false }
            do {
                let sync = FirestoreSync()
                let cloudRecords = try await sync.restoreAllItems()
                if cloudRecords.isEmpty {
                    showToast("云端无数据", isError: true)
                } else {
                    upsertCloudRecords(cloudRecords)
                    showToast("从云端恢复 \(cloudRecords.count) 件物品")
                }
            } catch {
                showToast("恢复失败: \(error.localizedDescription)", isError: true)
            }
        }
    }

    private func upsertCloudRecords(_ records: [CloudGuiWuRecord]) {
        let existingByID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })

        for record in records {
            let incoming = record.toGuiWuItem()
            if let existing = existingByID[record.id] {
                existing.name = incoming.name
                existing.price = incoming.price
                existing.date = incoming.date
                existing.createdAt = incoming.createdAt
                existing.category = incoming.category
                existing.imagePath = incoming.imagePath
                existing.latitude = incoming.latitude
                existing.longitude = incoming.longitude
                existing.locationName = incoming.locationName
                existing.status = incoming.status
                existing.resalePrice = incoming.resalePrice
                existing.retiredDate = incoming.retiredDate
                existing.targetDailyCost = incoming.targetDailyCost
                existing.warrantyEndDate = incoming.warrantyEndDate
                existing.maintenanceIntervalDays = incoming.maintenanceIntervalDays
                existing.lastMaintenanceDate = incoming.lastMaintenanceDate
                existing.currencyCode = incoming.currencyCode
                existing.exchangeRate = incoming.exchangeRate
                ReminderService.syncReminders(for: existing)
            } else {
                modelContext.insert(incoming)
                ReminderService.syncReminders(for: incoming)
            }
        }
    }

    private func showToast(_ message: String, isError: Bool = false) {
        withAnimation(.snappy(duration: 0.25)) {
            toast = (message, isError)
        }
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            withAnimation(.easeOut(duration: 0.25)) {
                if toast?.message == message {
                    toast = nil
                }
            }
        }
    }
}
