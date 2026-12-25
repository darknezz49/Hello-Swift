import PhotosUI
import SwiftData
import SwiftUI

struct AddEditScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let itemToEdit: GuiWuItem?

    // Core Fields
    @State private var name: String
    @State private var priceText: String
    @State private var selectedCurrency: GuiWuCurrency
    @State private var exchangeRateText: String
    @State private var selectedDate: Date
    @State private var selectedCategory: String
    @State private var imagePath: String
    @State private var previewImage: UIImage?
    @State private var latitude: Double
    @State private var longitude: Double
    @State private var locationName: String

    // Lifecycle & Payback Goal
    @State private var status: ItemStatus
    @State private var resalePriceText: String
    @State private var retiredDate: Date
    @State private var targetDailyCostText: String

    // Warranty & Maintenance
    @State private var hasWarranty: Bool
    @State private var warrantyEndDate: Date
    @State private var hasMaintenance: Bool
    @State private var maintenanceIntervalDays: Int
    @State private var lastMaintenanceDate: Date

    // UI State
    @State private var errorMessage = ""
    @State private var showCamera = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var locationManager = LocationManager()
    @State private var categoryStore = CategoryStore.shared
    @State private var showAddCategoryAlert = false
    @State private var showCategoryManager = false
    @State private var newCategoryName = ""
    @State private var toastMessage: String?

    private let maintenancePresetDays = [30, 60, 90, 180, 365]

    init(itemToEdit: GuiWuItem?) {
        self.itemToEdit = itemToEdit
        let prefs = AppPreferences.shared

        _name = State(initialValue: itemToEdit?.name ?? "")
        if let price = itemToEdit?.price {
            _priceText = State(initialValue: GuiWuFormat.priceNumber(price))
        } else {
            _priceText = State(initialValue: "")
        }

        let initialCurrency = itemToEdit?.currency ?? .cny
        _selectedCurrency = State(initialValue: initialCurrency)
        let initialRate = itemToEdit?.effectiveExchangeRate ?? prefs.exchangeRate(for: initialCurrency)
        _exchangeRateText = State(initialValue: String(format: "%.4f", initialRate))

        _selectedDate = State(initialValue: itemToEdit?.date ?? Date())
        _selectedCategory = State(initialValue: itemToEdit?.displayCategory ?? GuiWuCategory.defaultCategory)
        let storedPath = itemToEdit?.imagePath ?? ""
        _imagePath = State(initialValue: storedPath)
        _previewImage = State(initialValue: PhotoStorage.loadImage(for: storedPath))
        _latitude = State(initialValue: itemToEdit?.latitude ?? 0.0)
        _longitude = State(initialValue: itemToEdit?.longitude ?? 0.0)
        _locationName = State(initialValue: itemToEdit?.locationName ?? "")

        _status = State(initialValue: itemToEdit?.status ?? .active)
        if let resale = itemToEdit?.resalePrice, resale > 0 {
            _resalePriceText = State(initialValue: GuiWuFormat.priceNumber(resale))
        } else {
            _resalePriceText = State(initialValue: "")
        }
        _retiredDate = State(initialValue: itemToEdit?.retiredDate ?? Date())

        if let target = itemToEdit?.targetDailyCost, target > 0 {
            _targetDailyCostText = State(initialValue: GuiWuFormat.priceNumber(target))
        } else {
            _targetDailyCostText = State(initialValue: "")
        }

        let existingWarranty = itemToEdit?.warrantyEndDate
        _hasWarranty = State(initialValue: existingWarranty != nil)
        let defaultWarranty = Calendar.current.date(byAdding: .year, value: 1, to: itemToEdit?.date ?? Date()) ?? Date()
        _warrantyEndDate = State(initialValue: existingWarranty ?? defaultWarranty)

        let existingInterval = itemToEdit?.maintenanceIntervalDays ?? 0
        _hasMaintenance = State(initialValue: existingInterval > 0)
        _maintenanceIntervalDays = State(initialValue: existingInterval > 0 ? existingInterval : 90)
        _lastMaintenanceDate = State(initialValue: itemToEdit?.lastMaintenanceDate ?? itemToEdit?.date ?? Date())
    }

    var body: some View {
        ZStack {
            GuiWuBackdrop()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    photoSection
                    basicInfoSection
                    purchaseDateSection
                    categorySection
                    lifecycleAndPaybackSection
                    warrantyAndMaintenanceSection
                    locationSection

                    if !errorMessage.isEmpty {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle")
                            Text(errorMessage)
                        }
                        .font(.footnote)
                        .foregroundStyle(GuiWuTheme.destructive)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .guiWuGlassCard(cornerRadius: 14, tint: GuiWuTheme.destructive.opacity(0.12))
                    }

                    actionButtonsSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 36)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollEdgeEffectStyle(.soft, for: .all)

            if let toastMessage {
                VStack {
                    GuiWuGlassToast(message: toastMessage, isError: false)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .navigationTitle(itemToEdit == nil ? "添加新物品" : "修改物品")
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { capturedImage in
                savePickedImage(capturedImage)
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showCategoryManager) {
            CategoryManagerSheet()
        }
        .onChange(of: selectedPhotoItem) { _, newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    savePickedImage(uiImage)
                }
                selectedPhotoItem = nil
            }
        }
        .onChange(of: selectedCurrency) { _, newCurrency in
            let rate = AppPreferences.shared.exchangeRate(for: newCurrency)
            exchangeRateText = String(format: "%.4f", rate)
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
            Text("新分类将自动保存并设为当前物品分类。")
        }
    }

    // MARK: - Sections

    private var photoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("物品照片")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                if !imagePath.isEmpty {
                    Label("已拍照", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GuiWuTheme.accent)
                }
            }

            if let previewImage {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: previewImage)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: 190)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                    Button {
                        withAnimation(.snappy(duration: 0.2)) {
                            self.previewImage = nil
                            self.imagePath = ""
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(GuiWuTheme.primaryText)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .padding(10)
                    .accessibilityLabel("移除照片")
                }
            }

            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    Button {
                        if CameraPicker.isCameraAvailable {
                            showCamera = true
                        } else {
                            showToast("当前设备不支持相机，请点击右侧从相册选择")
                        }
                    } label: {
                        Label(imagePath.isEmpty ? "拍照" : "重新拍照", systemImage: "camera")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.glass)

                    PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                        Label("相册选择", systemImage: "photo.on.rectangle")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var basicInfoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("基本信息")
                .font(.footnote.weight(.medium))
                .foregroundStyle(GuiWuTheme.secondaryText)

            VStack(alignment: .leading, spacing: 6) {
                Text("物品名称")
                    .font(.caption)
                    .foregroundStyle(GuiWuTheme.tertiaryText)

                TextField("例如：降噪耳机、机械键盘", text: $name)
                    .font(.body)
                    .foregroundStyle(GuiWuTheme.primaryText)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .guiWuGlassCard(cornerRadius: 14, interactive: true)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("购入价格与币种")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)

                    Spacer()

                    Menu {
                        ForEach(GuiWuCurrency.allCases) { currency in
                            Button {
                                selectedCurrency = currency
                            } label: {
                                HStack {
                                    Text(currency.displayName)
                                    if selectedCurrency == currency {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(selectedCurrency.rawValue)
                                .font(.caption.weight(.semibold))
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                        }
                        .foregroundStyle(GuiWuTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .guiWuGlassCapsule(tint: GuiWuTheme.accent.opacity(0.14), interactive: true)
                    }
                }

                HStack(spacing: 6) {
                    Text(selectedCurrency.symbol)
                        .font(.body.weight(.medium))
                        .foregroundStyle(GuiWuTheme.secondaryText)

                    TextField("0.00", text: $priceText)
                        .font(.body)
                        .monospacedDigit()
                        .keyboardType(.decimalPad)
                        .foregroundStyle(GuiWuTheme.primaryText)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .guiWuGlassCard(cornerRadius: 14, interactive: true)

                if selectedCurrency != .cny {
                    HStack(spacing: 8) {
                        Text("汇率 1 \(selectedCurrency.rawValue) = ¥")
                            .font(.caption)
                            .foregroundStyle(GuiWuTheme.secondaryText)

                        TextField("汇率", text: $exchangeRateText)
                            .font(.caption)
                            .monospacedDigit()
                            .keyboardType(.decimalPad)
                            .frame(width: 64)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .guiWuGlassCard(cornerRadius: 8, interactive: true)

                        Spacer()

                        if let rawPrice = Double(priceText), let rate = Double(exchangeRateText), rate > 0 {
                            Text("≈ \(GuiWuFormat.currency(rawPrice * rate))")
                                .font(.caption.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(GuiWuTheme.accent)
                        }
                    }
                }
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var purchaseDateSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("购买日期")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                Text(GuiWuItem.isoDateString(from: selectedDate))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }

            DateDropdowns(selectedDate: $selectedDate)
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var categorySection: some View {
        let categories = categoryStore.selectableCategories(including: selectedCategory)
        let activeColor = GuiWuTheme.categoryColor(for: selectedCategory)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("物品分类")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                Button {
                    newCategoryName = ""
                    showAddCategoryAlert = true
                } label: {
                    Label("新建分类", systemImage: "plus")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(GuiWuTheme.accent)
                }
                .buttonStyle(.plain)
            }

            Menu {
                ForEach(categories, id: \.self) { cat in
                    Button {
                        selectedCategory = cat
                    } label: {
                        HStack {
                            Label(cat, systemImage: GuiWuCategory.symbolName(for: cat))
                            if selectedCategory == cat {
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
                HStack(spacing: 10) {
                    Image(systemName: GuiWuCategory.symbolName(for: selectedCategory))
                        .font(.subheadline)
                        .foregroundStyle(activeColor)

                    Text(selectedCategory)
                        .font(.body.weight(.medium))
                        .foregroundStyle(GuiWuTheme.primaryText)

                    Spacer()

                    Image(systemName: "chevron.up.chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .guiWuGlassCard(
                    cornerRadius: 14,
                    tint: activeColor.opacity(0.14),
                    interactive: true
                )
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var lifecycleAndPaybackSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("使用状态与回本目标")
                .font(.footnote.weight(.medium))
                .foregroundStyle(GuiWuTheme.secondaryText)

            GuiWuGlassSegmentedControl(
                options: ItemStatus.allCases,
                selection: $status,
                titleProvider: { $0.title }
            )

            if status == .sold {
                VStack(alignment: .leading, spacing: 6) {
                    Text("二手回血价 (\(selectedCurrency.rawValue))")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)

                    HStack(spacing: 6) {
                        Text(selectedCurrency.symbol)
                            .font(.body.weight(.medium))
                            .foregroundStyle(GuiWuTheme.secondaryText)
                        TextField("输入转手回收金额", text: $resalePriceText)
                            .font(.body)
                            .monospacedDigit()
                            .keyboardType(.decimalPad)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .guiWuGlassCard(cornerRadius: 14, interactive: true)
                }
            }

            if status.isEnded {
                DatePicker(
                    status == .sold ? "出让日期" : "退役日期",
                    selection: $retiredDate,
                    displayedComponents: .date
                )
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .tint(GuiWuTheme.accent)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("目标日均成本（可选，元/天）")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)

                    Spacer()

                    if let previewDays = estimatedPaybackDays {
                        Text("约 \(previewDays) 天回本")
                            .font(.caption2.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.accent)
                    }
                }

                HStack(spacing: 6) {
                    Text("¥")
                        .font(.body.weight(.medium))
                        .foregroundStyle(GuiWuTheme.secondaryText)
                    TextField("例如：1.00（达成后显示已回本）", text: $targetDailyCostText)
                        .font(.subheadline)
                        .monospacedDigit()
                        .keyboardType(.decimalPad)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .guiWuGlassCard(cornerRadius: 14, interactive: true)
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var warrantyAndMaintenanceSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("质保与维保提醒")
                .font(.footnote.weight(.medium))
                .foregroundStyle(GuiWuTheme.secondaryText)

            Toggle("记录保修截止日期", isOn: $hasWarranty)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .tint(GuiWuTheme.accent)

            if hasWarranty {
                DatePicker("保修截止", selection: $warrantyEndDate, displayedComponents: .date)
                    .font(.subheadline)
                    .foregroundStyle(GuiWuTheme.secondaryText)
                    .tint(GuiWuTheme.accent)
            }

            Rectangle()
                .fill(GuiWuTheme.hairline)
                .frame(height: 0.5)

            Toggle("开启耗材 / 维保周期提醒", isOn: $hasMaintenance)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.primaryText)
                .tint(GuiWuTheme.accent)

            if hasMaintenance {
                HStack {
                    Text("提醒周期")
                        .font(.subheadline)
                        .foregroundStyle(GuiWuTheme.secondaryText)
                    Spacer()
                    Menu {
                        ForEach(maintenancePresetDays, id: \.self) { days in
                            Button("每 \(days) 天") {
                                maintenanceIntervalDays = days
                            }
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Text("每 \(maintenanceIntervalDays) 天")
                                .font(.subheadline.weight(.medium))
                                .monospacedDigit()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                        }
                        .foregroundStyle(GuiWuTheme.primaryText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .guiWuGlassCapsule(interactive: true)
                    }
                }

                DatePicker("上次维护 / 更换", selection: $lastMaintenanceDate, displayedComponents: .date)
                    .font(.subheadline)
                    .foregroundStyle(GuiWuTheme.secondaryText)
                    .tint(GuiWuTheme.accent)
            }
        }
        .padding(16)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var locationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("购买地点")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                if !locationName.isEmpty {
                    Button("清除") {
                        locationName = ""
                        latitude = 0.0
                        longitude = 0.0
                    }
                    .font(.caption)
                    .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }

            HStack(spacing: 12) {
                Button {
                    Task {
                        if let resolved = await locationManager.fetchCurrentLocation() {
                            latitude = resolved.latitude
                            longitude = resolved.longitude
                            locationName = resolved.name
                        } else if let err = locationManager.errorMessage {
                            showToast(err)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        if locationManager.isLocating {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "location")
                        }
                        Text(locationName.isEmpty ? "获取位置" : "重新定位")
                            .font(.subheadline.weight(.medium))
                    }
                    .padding(.vertical, 3)
                }
                .buttonStyle(.glass)
                .disabled(locationManager.isLocating)

                if !locationName.isEmpty {
                    Text(locationName)
                        .font(.footnote)
                        .foregroundStyle(GuiWuTheme.accent)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text("可选，记录物品购买位置")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .guiWuGlassCard(cornerRadius: 22)
    }

    private var actionButtonsSection: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    dismiss()
                } label: {
                    Text("取消")
                        .font(.body.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glass)

                Button {
                    saveItem()
                } label: {
                    Text("保存")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .tint(GuiWuTheme.accent)
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Helpers

    private var estimatedPaybackDays: Int? {
        guard let rawPrice = Double(priceText),
              let target = Double(targetDailyCostText),
              rawPrice > 0, target > 0
        else { return nil }
        let rate = selectedCurrency == .cny ? 1.0 : (Double(exchangeRateText) ?? selectedCurrency.defaultRateToCNY)
        let resale = status == .sold ? (Double(resalePriceText) ?? 0.0) : 0.0
        let netCNY = max((rawPrice - resale) * max(rate, 0.0001), 0)
        return max(Int(ceil(netCNY / target)), 1)
    }

    private func savePickedImage(_ image: UIImage) {
        do {
            let storedFilename = try PhotoStorage.save(image)
            imagePath = storedFilename
            previewImage = image
        } catch {
            showToast("保存照片失败，请重试")
        }
    }

    private func saveItem() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalizedPrice = priceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty, let parsedPrice = Double(normalizedPrice), parsedPrice >= 0 else {
            errorMessage = "请填写正确的名称和数字格式的价格！"
            return
        }

        let rate: Double
        if selectedCurrency == .cny {
            rate = 1.0
        } else if let parsedRate = Double(exchangeRateText), parsedRate > 0 {
            rate = parsedRate
        } else {
            rate = AppPreferences.shared.exchangeRate(for: selectedCurrency)
        }

        let parsedResale = status == .sold ? max(Double(resalePriceText) ?? 0.0, 0.0) : 0.0
        let parsedRetiredDate: Date? = status.isEnded ? retiredDate : nil
        let parsedTargetDaily = max(Double(targetDailyCostText) ?? 0.0, 0.0)
        let parsedWarrantyDate: Date? = hasWarranty ? warrantyEndDate : nil
        let parsedMaintenanceInterval = hasMaintenance ? max(maintenanceIntervalDays, 1) : 0
        let parsedLastMaintenance: Date? = hasMaintenance ? lastMaintenanceDate : nil

        errorMessage = ""

        let savedItem: GuiWuItem
        if let existing = itemToEdit {
            existing.name = trimmedName
            existing.price = parsedPrice
            existing.date = selectedDate
            existing.category = selectedCategory
            existing.imagePath = imagePath
            existing.latitude = latitude
            existing.longitude = longitude
            existing.locationName = locationName
            existing.status = status
            existing.resalePrice = parsedResale
            existing.retiredDate = parsedRetiredDate
            existing.targetDailyCost = parsedTargetDaily
            existing.warrantyEndDate = parsedWarrantyDate
            existing.maintenanceIntervalDays = parsedMaintenanceInterval
            existing.lastMaintenanceDate = parsedLastMaintenance
            existing.currencyCode = selectedCurrency.rawValue
            existing.exchangeRate = rate
            savedItem = existing
        } else {
            let newItem = GuiWuItem(
                name: trimmedName,
                price: parsedPrice,
                date: selectedDate,
                createdAt: Date(),
                category: selectedCategory,
                imagePath: imagePath,
                latitude: latitude,
                longitude: longitude,
                locationName: locationName,
                status: status,
                resalePrice: parsedResale,
                retiredDate: parsedRetiredDate,
                targetDailyCost: parsedTargetDaily,
                warrantyEndDate: parsedWarrantyDate,
                maintenanceIntervalDays: parsedMaintenanceInterval,
                lastMaintenanceDate: parsedLastMaintenance,
                currencyCode: selectedCurrency.rawValue,
                exchangeRate: rate
            )
            modelContext.insert(newItem)
            savedItem = newItem
        }

        ReminderService.syncReminders(for: savedItem)
        dismiss()
    }

    private func handleAddCategory() {
        let result = categoryStore.addCategory(newCategoryName)
        newCategoryName = ""
        switch result {
        case .added(let name):
            selectedCategory = name
            showToast("已添加并选中分类「\(name)」")
        case .alreadyExists(let name):
            selectedCategory = name
            showToast("分类「\(name)」已存在，已自动选中")
        case .invalid(let reason):
            showToast(reason)
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.snappy(duration: 0.25)) {
            toastMessage = text
        }
        Task {
            try? await Task.sleep(for: .seconds(2.4))
            withAnimation(.easeOut(duration: 0.25)) {
                if toastMessage == text {
                    toastMessage = nil
                }
            }
        }
    }
}
