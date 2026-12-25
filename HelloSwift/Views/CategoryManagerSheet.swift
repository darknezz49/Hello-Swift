import SwiftData
import SwiftUI

struct CategoryManagerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var items: [GuiWuItem]

    @State private var categoryStore = CategoryStore.shared
    @State private var editingTarget: CategoryEditTarget?
    @State private var categoryPendingDelete: String?
    @State private var toast: (message: String, isError: Bool)?

    private struct CategoryEditTarget: Identifiable {
        let id = UUID()
        let existingName: String?
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GuiWuBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        sectionBlock(
                            title: "自定义分类",
                            subtitle: "支持新建、重命名、更改图标与配色或删除",
                            categories: categoryStore.customCategories,
                            isCustom: true
                        )

                        sectionBlock(
                            title: "默认分类",
                            subtitle: "可自定义图标与配色（保留默认名称）",
                            categories: GuiWuCategory.defaultCategories,
                            isCustom: false
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 32)
                }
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
            .navigationTitle("分类管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("完成") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editingTarget = CategoryEditTarget(existingName: nil)
                    } label: {
                        Label("新建", systemImage: "plus")
                    }
                }
            }
            .sheet(item: $editingTarget) { target in
                CategoryEditorSheet(
                    existingName: target.existingName,
                    isDefault: target.existingName.map { categoryStore.isDefaultCategory($0) } ?? false,
                    items: items
                ) { message, isError in
                    showToast(message, isError: isError)
                }
            }
            .alert(
                "删除分类",
                isPresented: Binding(
                    get: { categoryPendingDelete != nil },
                    set: { if !$0 { categoryPendingDelete = nil } }
                ),
                presenting: categoryPendingDelete
            ) { name in
                Button("删除", role: .destructive) {
                    categoryStore.deleteCustomCategory(name, items: items)
                    categoryPendingDelete = nil
                    showToast("已删除分类「\(name)」，关联物品已归入「其他」")
                }
                Button("取消", role: .cancel) {
                    categoryPendingDelete = nil
                }
            } message: { name in
                Text("删除分类「\(name)」后，该分类下的物品将自动归入「其他」，物品本身不会被删除。")
            }
        }
    }

    @ViewBuilder
    private func sectionBlock(
        title: String,
        subtitle: String,
        categories: [String],
        isCustom: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(GuiWuTheme.primaryText)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(GuiWuTheme.tertiaryText)
            }

            if categories.isEmpty {
                Button {
                    editingTarget = CategoryEditTarget(existingName: nil)
                } label: {
                    HStack {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(GuiWuTheme.accent)
                        Text("点击创建第一个自定义分类")
                            .font(.subheadline)
                            .foregroundStyle(GuiWuTheme.secondaryText)
                        Spacer()
                    }
                    .padding(16)
                    .guiWuGlassCard(cornerRadius: 18, interactive: true)
                }
                .buttonStyle(.plain)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(categories.enumerated()), id: \.element) { idx, cat in
                        let color = GuiWuTheme.categoryColor(for: cat)
                        let count = items.filter { $0.displayCategory == cat }.count

                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(color.opacity(0.16))
                                Image(systemName: GuiWuCategory.symbolName(for: cat))
                                    .font(.subheadline)
                                    .foregroundStyle(color)
                            }
                            .frame(width: 34, height: 34)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(cat)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(GuiWuTheme.primaryText)
                                Text("\(count) 件物品")
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(GuiWuTheme.tertiaryText)
                            }

                            Spacer()

                            Button {
                                editingTarget = CategoryEditTarget(existingName: cat)
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(GuiWuTheme.secondaryText)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(.regular.interactive(), in: Circle())

                            if isCustom {
                                Button(role: .destructive) {
                                    categoryPendingDelete = cat
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(GuiWuTheme.destructive)
                                        .frame(width: 30, height: 30)
                                }
                                .buttonStyle(.plain)
                                .glassEffect(.regular.interactive(), in: Circle())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)

                        if idx < categories.count - 1 {
                            Rectangle()
                                .fill(GuiWuTheme.hairline)
                                .frame(height: 0.5)
                                .padding(.leading, 60)
                        }
                    }
                }
                .guiWuGlassCard(cornerRadius: 20)
            }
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

private struct CategoryEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let existingName: String?
    let isDefault: Bool
    let items: [GuiWuItem]
    let onComplete: (String, Bool) -> Void

    @State private var name: String
    @State private var selectedSymbol: String
    @State private var selectedColorIndex: Int

    init(
        existingName: String?,
        isDefault: Bool,
        items: [GuiWuItem],
        onComplete: @escaping (String, Bool) -> Void
    ) {
        self.existingName = existingName
        self.isDefault = isDefault
        self.items = items
        self.onComplete = onComplete
        _name = State(initialValue: existingName ?? "")
        if let existingName {
            _selectedSymbol = State(initialValue: CategoryStore.shared.symbolName(for: existingName))
            _selectedColorIndex = State(initialValue: CategoryStore.shared.colorIndex(for: existingName, paletteCount: GuiWuTheme.chartPalette.count))
        } else {
            _selectedSymbol = State(initialValue: "tag")
            _selectedColorIndex = State(initialValue: 0)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GuiWuBackdrop()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Preview tile
                        HStack(spacing: 14) {
                            let color = GuiWuTheme.chartColor(at: selectedColorIndex)
                            ZStack {
                                Circle()
                                    .fill(color.opacity(0.18))
                                Image(systemName: selectedSymbol)
                                    .font(.title3)
                                    .foregroundStyle(color)
                            }
                            .frame(width: 48, height: 48)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "新分类预览" : name)
                                    .font(.headline.weight(.medium))
                                    .foregroundStyle(GuiWuTheme.primaryText)
                                Text(isDefault ? "默认分类（仅可调整图标与颜色）" : "自定义分类")
                                    .font(.caption)
                                    .foregroundStyle(GuiWuTheme.tertiaryText)
                            }

                            Spacer()
                        }
                        .padding(16)
                        .guiWuGlassCard(cornerRadius: 20, tint: GuiWuTheme.chartColor(at: selectedColorIndex).opacity(0.10))

                        // Name field
                        if !isDefault {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("分类名称")
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(GuiWuTheme.secondaryText)

                                TextField("例如：书籍、运动、咖啡、露营", text: $name)
                                    .font(.body)
                                    .foregroundStyle(GuiWuTheme.primaryText)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 12)
                                    .guiWuGlassCard(cornerRadius: 14, interactive: true)
                            }
                            .padding(16)
                            .guiWuGlassCard(cornerRadius: 20)
                        }

                        // Color picker
                        VStack(alignment: .leading, spacing: 12) {
                            Text("低饱和度配色")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(GuiWuTheme.secondaryText)

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 12) {
                                ForEach(Array(GuiWuTheme.chartPalette.enumerated()), id: \.offset) { idx, color in
                                    Button {
                                        selectedColorIndex = idx
                                    } label: {
                                        ZStack {
                                            Circle()
                                                .fill(color)
                                                .frame(width: 34, height: 34)
                                            if selectedColorIndex == idx {
                                                Circle()
                                                    .strokeBorder(.white, lineWidth: 2.5)
                                                    .frame(width: 26, height: 26)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(16)
                        .guiWuGlassCard(cornerRadius: 20)

                        // Symbol picker
                        VStack(alignment: .leading, spacing: 12) {
                            Text("分类图标")
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(GuiWuTheme.secondaryText)

                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 6), spacing: 10) {
                                ForEach(GuiWuCategory.iconChoices, id: \.self) { symbol in
                                    let isSelected = selectedSymbol == symbol
                                    let color = GuiWuTheme.chartColor(at: selectedColorIndex)
                                    Button {
                                        selectedSymbol = symbol
                                    } label: {
                                        Image(systemName: symbol)
                                            .font(.body)
                                            .foregroundStyle(isSelected ? color : GuiWuTheme.secondaryText)
                                            .frame(width: 42, height: 42)
                                    }
                                    .buttonStyle(.plain)
                                    .glassEffect(
                                        isSelected ? .regular.tint(color.opacity(0.24)).interactive() : .regular.interactive(),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    )
                                }
                            }
                        }
                        .padding(16)
                        .guiWuGlassCard(cornerRadius: 20)
                    }
                    .padding(16)
                }
                .scrollEdgeEffectStyle(.soft, for: .all)
            }
            .navigationTitle(existingName == nil ? "新建分类" : "编辑分类")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func save() {
        let store = CategoryStore.shared
        if let existingName {
            let result = store.renameCustomCategory(
                from: existingName,
                to: name,
                symbolName: selectedSymbol,
                colorIndex: selectedColorIndex,
                items: items
            )
            switch result {
            case .added(let saved):
                onComplete("已更新分类「\(saved)」", false)
                dismiss()
            case .alreadyExists(let dup):
                onComplete("分类「\(dup)」已存在", true)
            case .invalid(let reason):
                onComplete(reason, true)
            }
        } else {
            let result = store.addCategory(
                name,
                symbolName: selectedSymbol,
                colorIndex: selectedColorIndex
            )
            switch result {
            case .added(let saved):
                onComplete("已创建分类「\(saved)」", false)
                dismiss()
            case .alreadyExists(let dup):
                onComplete("分类「\(dup)」已存在", true)
            case .invalid(let reason):
                onComplete(reason, true)
            }
        }
    }
}
