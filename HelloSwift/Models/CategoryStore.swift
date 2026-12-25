import Foundation
import Observation

struct CategoryStyle: Codable, Equatable {
    var symbolName: String
    var colorIndex: Int
}

enum AddCategoryResult {
    case added(String)
    case alreadyExists(String)
    case invalid(String)
}

@Observable
final class CategoryStore {
    static let shared = CategoryStore()

    private static let customKey = "guiwu_custom_categories_v1"
    private static let stylesKey = "guiwu_category_styles_v1"

    private(set) var customCategories: [String]
    private(set) var styleOverrides: [String: CategoryStyle]

    private init() {
        let saved = UserDefaults.standard.stringArray(forKey: Self.customKey) ?? []
        self.customCategories = saved.filter { name in
            !name.isEmpty &&
            name != GuiWuCategory.allFilter &&
            !GuiWuCategory.defaultCategories.contains(name)
        }

        if let data = UserDefaults.standard.data(forKey: Self.stylesKey),
           let decoded = try? JSONDecoder().decode([String: CategoryStyle].self, from: data) {
            self.styleOverrides = decoded
        } else {
            self.styleOverrides = [:]
        }
    }

    var selectableCategories: [String] {
        GuiWuCategory.defaultCategories + customCategories
    }

    func isDefaultCategory(_ name: String) -> Bool {
        GuiWuCategory.defaultCategories.contains(name)
    }

    func selectableCategories(including items: [GuiWuItem]) -> [String] {
        var result = selectableCategories
        var seen = Set(result)
        for item in items {
            let cat = item.displayCategory
            if !seen.contains(cat) {
                seen.insert(cat)
                result.append(cat)
            }
        }
        return result
    }

    func selectableCategories(including extraCategory: String?) -> [String] {
        var result = selectableCategories
        if let extra = extraCategory?.trimmingCharacters(in: .whitespacesAndNewlines),
           !extra.isEmpty,
           !result.contains(extra) {
            result.append(extra)
        }
        return result
    }

    func symbolName(for category: String) -> String {
        if let custom = styleOverrides[category]?.symbolName, !custom.isEmpty {
            return custom
        }
        return GuiWuCategory.defaultSymbolName(for: category)
    }

    func colorIndex(for category: String, paletteCount: Int) -> Int {
        guard paletteCount > 0 else { return 0 }
        if let override = styleOverrides[category]?.colorIndex {
            return abs(override) % paletteCount
        }
        if let idx = GuiWuCategory.defaultCategories.firstIndex(of: category) {
            return idx % paletteCount
        }
        let hash = category.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
        return abs(hash) % paletteCount
    }

    @discardableResult
    func addCategory(
        _ rawName: String,
        symbolName: String? = nil,
        colorIndex: Int? = nil
    ) -> AddCategoryResult {
        let trimmed = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid("分类名称不能为空")
        }
        guard trimmed != GuiWuCategory.allFilter else {
            return .invalid("「全部」为系统保留筛选名称")
        }
        if selectableCategories.contains(trimmed) {
            return .alreadyExists(trimmed)
        }

        customCategories.append(trimmed)
        if let symbolName, let colorIndex {
            styleOverrides[trimmed] = CategoryStyle(symbolName: symbolName, colorIndex: colorIndex)
        } else if let symbolName {
            let fallbackIdx = self.colorIndex(for: trimmed, paletteCount: 11)
            styleOverrides[trimmed] = CategoryStyle(symbolName: symbolName, colorIndex: fallbackIdx)
        }
        persist()
        return .added(trimmed)
    }

    func updateStyle(for category: String, symbolName: String, colorIndex: Int) {
        styleOverrides[category] = CategoryStyle(symbolName: symbolName, colorIndex: colorIndex)
        persist()
    }

    /// Renames a custom category and migrates all items referencing it.
    @discardableResult
    func renameCustomCategory(
        from oldName: String,
        to rawNewName: String,
        symbolName: String,
        colorIndex: Int,
        items: [GuiWuItem]
    ) -> AddCategoryResult {
        guard !isDefaultCategory(oldName) else {
            updateStyle(for: oldName, symbolName: symbolName, colorIndex: colorIndex)
            return .added(oldName)
        }

        let trimmed = rawNewName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .invalid("分类名称不能为空")
        }
        guard trimmed != GuiWuCategory.allFilter else {
            return .invalid("「全部」为系统保留筛选名称")
        }
        if trimmed != oldName && selectableCategories.contains(trimmed) {
            return .alreadyExists(trimmed)
        }

        if let idx = customCategories.firstIndex(of: oldName) {
            customCategories[idx] = trimmed
        } else if !customCategories.contains(trimmed) {
            customCategories.append(trimmed)
        }

        styleOverrides.removeValue(forKey: oldName)
        styleOverrides[trimmed] = CategoryStyle(symbolName: symbolName, colorIndex: colorIndex)

        if trimmed != oldName {
            for item in items where item.displayCategory == oldName {
                item.category = trimmed
            }
        }

        persist()
        return .added(trimmed)
    }

    /// Deletes a custom category and safely moves its items to "其他".
    func deleteCustomCategory(_ name: String, items: [GuiWuItem]) {
        guard !isDefaultCategory(name) else { return }
        customCategories.removeAll { $0 == name }
        styleOverrides.removeValue(forKey: name)
        for item in items where item.displayCategory == name {
            item.category = GuiWuCategory.defaultCategory
        }
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(customCategories, forKey: Self.customKey)
        if let data = try? JSONEncoder().encode(styleOverrides) {
            UserDefaults.standard.set(data, forKey: Self.stylesKey)
        }
    }
}
