import CoreLocation
import MapKit
import SwiftData
import SwiftUI

struct ItemDetailScreen: View {
    let itemId: String
    @Binding var path: NavigationPath

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var items: [GuiWuItem]

    @State private var prefs = AppPreferences.shared
    @State private var showDeleteAlert = false
    @State private var showFullscreenPhoto = false
    @State private var toastMessage: String?

    private var item: GuiWuItem? {
        items.first { $0.id == itemId }
    }

    var body: some View {
        ZStack {
            GuiWuBackdrop()

            if let item {
                detailScrollView(for: item)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "doc.questionmark")
                        .font(.system(size: 32, weight: .ultraLight))
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                    Text("物品不存在或已被删除")
                        .font(.subheadline)
                        .foregroundStyle(GuiWuTheme.secondaryText)
                }
                .padding(32)
                .guiWuGlassCard(cornerRadius: 22)
            }

            if let toastMessage {
                VStack {
                    GuiWuGlassToast(message: toastMessage, isError: false)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .navigationTitle(item?.name ?? "物品详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let item {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        path.append(AppRoute.edit(item.id))
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .accessibilityLabel("编辑")

                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        Image(systemName: "trash")
                    }
                    .accessibilityLabel("删除")
                }
            }
        }
        .alert("确认删除", isPresented: $showDeleteAlert) {
            Button("删除", role: .destructive) {
                if let item {
                    ReminderService.removeReminders(for: item.id)
                    if !item.imagePath.isEmpty {
                        PhotoStorage.deletePhoto(for: item.imagePath)
                    }
                    modelContext.delete(item)
                    dismiss()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("确定要删除【\(item?.name ?? "")】吗？此操作不可恢复。")
        }
        .fullScreenCover(isPresented: $showFullscreenPhoto) {
            if let item, let image = PhotoStorage.loadImage(for: item.imagePath) {
                fullscreenPhotoViewer(image: image)
            }
        }
    }

    @ViewBuilder
    private func detailScrollView(for item: GuiWuItem) -> some View {
        let categoryColor = GuiWuTheme.categoryColor(for: item.displayCategory)
        let statusColor = GuiWuTheme.statusColor(for: item.status)
        let masked = prefs.isPrivacyModeEnabled

        ScrollView {
            VStack(spacing: 16) {
                if let image = PhotoStorage.loadImage(for: item.imagePath) {
                    Button {
                        showFullscreenPhoto = true
                    } label: {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 270)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 24, style: .continuous)
                                    .strokeBorder(GuiWuTheme.hairline, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }

                // Basic info card
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Text("基本信息")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(GuiWuTheme.primaryText)

                        Spacer()

                        Label(item.status.title, systemImage: item.status.symbolName)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(statusColor)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(statusColor.opacity(0.14)))

                        Label(item.displayCategory, systemImage: GuiWuCategory.symbolName(for: item.displayCategory))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(categoryColor)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(categoryColor.opacity(0.14)))
                    }

                    VStack(spacing: 0) {
                        detailRow(label: "名称", value: item.name)
                        rowDivider
                        detailRow(
                            label: "购入价格",
                            value: item.currency == .cny
                                ? GuiWuFormat.currency(item.priceInCNY, masked: masked)
                                : "\(GuiWuFormat.originalCurrency(item.price, currency: item.currency, masked: masked)) (≈ \(GuiWuFormat.currency(item.priceInCNY, masked: masked)))",
                            emphasized: true
                        )

                        if item.status == .sold {
                            rowDivider
                            detailRow(
                                label: "二手回血",
                                value: GuiWuFormat.currency(item.resalePriceInCNY, masked: masked),
                                accentValue: true
                            )
                            rowDivider
                            detailRow(
                                label: "实际净成本",
                                value: GuiWuFormat.currency(item.netCostInCNY, masked: masked),
                                emphasized: true
                            )
                        }

                        rowDivider
                        detailRow(label: "购买日期", value: item.formattedDate)

                        if item.status.isEnded, let retired = item.retiredDate {
                            rowDivider
                            detailRow(
                                label: item.status == .sold ? "出让日期" : "退役日期",
                                value: GuiWuItem.isoDateString(from: retired)
                            )
                        }

                        rowDivider
                        detailRow(
                            label: item.status.isEnded ? "累计陪伴" : "已陪伴",
                            value: item.status.isEnded ? "\(item.daysOwned) 天（已定格）" : "\(item.daysOwned) 天"
                        )
                        rowDivider
                        detailRow(
                            label: "真实日均",
                            value: GuiWuFormat.dailyCost(item.dailyCost, masked: masked),
                            accentValue: true
                        )
                    }
                }
                .padding(18)
                .guiWuGlassCard(cornerRadius: 24)

                // Payback goal card
                if let progress = item.paybackProgress {
                    paybackCard(for: item, progress: progress, masked: masked)
                }

                // Warranty & Maintenance card
                if item.warrantyEndDate != nil || item.maintenanceIntervalDays > 0 {
                    warrantyMaintenanceCard(for: item)
                }

                // Location card
                if item.hasLocation {
                    locationCard(for: item)
                }

                // Bottom actions
                GlassEffectContainer(spacing: 12) {
                    HStack(spacing: 12) {
                        Button {
                            path.append(AppRoute.edit(item.id))
                        } label: {
                            Label("编辑", systemImage: "pencil")
                                .font(.body.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)

                        Button(role: .destructive) {
                            showDeleteAlert = true
                        } label: {
                            Label("删除", systemImage: "trash")
                                .font(.body.weight(.medium))
                                .foregroundStyle(GuiWuTheme.destructive)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .buttonStyle(.glass)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 32)
        }
        .scrollEdgeEffectStyle(.soft, for: .all)
    }

    private func paybackCard(for item: GuiWuItem, progress: Double, masked: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("回本进度", systemImage: item.isPaidBack ? "checkmark.seal" : "chart.line.uptrend.xyaxis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.primaryText)

                Spacer()

                Text(item.isPaidBack ? "已回本" : "\(Int((progress * 100).rounded()))%")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(item.isPaidBack ? GuiWuTheme.accent : GuiWuTheme.secondaryText)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(item.isPaidBack ? GuiWuTheme.accentSubtle : GuiWuTheme.hairline))
            }

            PaybackProgressBar(progress: progress, isPaidBack: item.isPaidBack)

            HStack {
                Text("目标日均：\(GuiWuFormat.dailyCost(item.targetDailyCost, masked: masked))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(GuiWuTheme.secondaryText)

                Spacer()

                if let remaining = item.remainingDaysToPayback {
                    Text("距达标还需约 \(remaining) 天")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(GuiWuTheme.tertiaryText)
                } else {
                    Text("已达成长期主义目标")
                        .font(.caption)
                        .foregroundStyle(GuiWuTheme.accent)
                }
            }
        }
        .padding(18)
        .guiWuGlassCard(cornerRadius: 24, tint: item.isPaidBack ? GuiWuTheme.accent.opacity(0.08) : nil)
    }

    private func warrantyMaintenanceCard(for item: GuiWuItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("质保与维保", systemImage: "shield.checkered")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(GuiWuTheme.primaryText)

            if let warrantyDate = item.warrantyEndDate, let daysLeft = item.warrantyDaysRemaining {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("质保截止 \(GuiWuItem.isoDateString(from: warrantyDate))")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)
                        Text(daysLeft >= 0 ? "在保中，剩余 \(daysLeft) 天" : "已过保 \(abs(daysLeft)) 天")
                            .font(.caption)
                            .monospacedDigit()
                            .foregroundStyle(daysLeft < 0 ? GuiWuTheme.tertiaryText : (daysLeft <= 30 ? GuiWuTheme.warning : GuiWuTheme.accent))
                    }
                    Spacer()
                }
            }

            if item.warrantyEndDate != nil && item.maintenanceIntervalDays > 0 {
                rowDivider
            }

            if item.maintenanceIntervalDays > 0, let nextDate = item.nextMaintenanceDate {
                let remaining = item.maintenanceDaysRemaining ?? 0
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("维保周期：每 \(item.maintenanceIntervalDays) 天")
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(GuiWuTheme.primaryText)
                        Text(
                            remaining >= 0
                                ? "下次提醒 \(GuiWuItem.isoDateString(from: nextDate))（剩余 \(remaining) 天）"
                                : "已超过计划维护时间 \(abs(remaining)) 天"
                        )
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(remaining <= 0 ? GuiWuTheme.warning : GuiWuTheme.secondaryText)
                    }

                    Spacer(minLength: 8)

                    Button("已维护") {
                        item.lastMaintenanceDate = Date()
                        ReminderService.syncReminders(for: item)
                        showToast("已更新维护日期并重置下次提醒")
                    }
                    .font(.caption.weight(.medium))
                    .buttonStyle(.glass)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private func locationCard(for item: GuiWuItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "mappin.and.ellipse")
                    .foregroundStyle(GuiWuTheme.accent)
                Text("购买地点")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.primaryText)
            }

            Text(item.locationName)
                .font(.body)
                .foregroundStyle(GuiWuTheme.primaryText)

            if item.hasValidCoordinates {
                let coordinate = CLLocationCoordinate2D(latitude: item.latitude, longitude: item.longitude)
                let region = MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
                )

                Map(initialPosition: .region(region), interactionModes: []) {
                    Marker(item.name, coordinate: coordinate)
                        .tint(GuiWuTheme.accent)
                }
                .frame(height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(GuiWuTheme.hairline, lineWidth: 0.5)
                )
            }

            Button {
                openInMaps(item: item)
            } label: {
                Label("在地图中查看", systemImage: "map")
                    .font(.subheadline.weight(.medium))
                    .padding(.vertical, 2)
            }
            .buttonStyle(.glass)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .guiWuGlassCard(cornerRadius: 24)
    }

    private func detailRow(
        label: String,
        value: String,
        emphasized: Bool = false,
        accentValue: Bool = false
    ) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(GuiWuTheme.secondaryText)
                .frame(width: 82, alignment: .leading)

            Spacer(minLength: 8)

            Text(value)
                .font(emphasized ? .subheadline.weight(.semibold) : .subheadline)
                .monospacedDigit()
                .foregroundStyle(accentValue ? GuiWuTheme.accent : GuiWuTheme.primaryText)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 10)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(GuiWuTheme.hairline)
            .frame(height: 0.5)
    }

    private func openInMaps(item: GuiWuItem) {
        let location = CLLocation(latitude: item.latitude, longitude: item.longitude)
        let address = item.locationName.isEmpty ? nil : MKAddress(fullAddress: item.locationName, shortAddress: item.locationName)
        let mapItem = MKMapItem(location: location, address: address)
        mapItem.name = item.name
        mapItem.openInMaps(launchOptions: nil)
    }

    private func fullscreenPhotoViewer(image: UIImage) -> some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(16)

            Button {
                showFullscreenPhoto = false
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Circle())
            .padding(20)
            .accessibilityLabel("关闭预览")
        }
    }

    private func showToast(_ text: String) {
        withAnimation(.snappy(duration: 0.25)) {
            toastMessage = text
        }
        Task {
            try? await Task.sleep(for: .seconds(2.2))
            withAnimation(.easeOut(duration: 0.25)) {
                if toastMessage == text {
                    toastMessage = nil
                }
            }
        }
    }
}
