import SwiftUI
import SwiftData

struct AddEditScreen: View {
    @Binding var path: NavigationPath
    var itemToEdit: GuiWuItem?
    @Environment(\.modelContext) private var modelContext

    @State private var name: String
    @State private var priceText: String
    @State private var selectedDate: Date
    @State private var errorMessage = ""

    init(path: Binding<NavigationPath>, itemToEdit: GuiWuItem?) {
        self._path = path
        self.itemToEdit = itemToEdit
        self._name = State(initialValue: itemToEdit?.name ?? "")
        self._priceText = State(initialValue: itemToEdit.map { String(format: "%.0f", $0.price) } ?? "")
        self._selectedDate = State(initialValue: itemToEdit?.date ?? Date())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text(itemToEdit == nil ? "添加新物品" : "修改物品")
                .font(.title2.bold())

            TextField("物品名称", text: $name)
                .textFieldStyle(.roundedBorder)

            TextField("购入价格 (元)", text: $priceText)
                .textFieldStyle(.roundedBorder)
                .keyboardType(.decimalPad)

            VStack(alignment: .leading, spacing: 8) {
                Text("购买日期")
                    .font(.subheadline)
                DatePicker("", selection: $selectedDate, displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
            }

            if !errorMessage.isEmpty {
                Text(errorMessage)
                    .foregroundStyle(.red)
                    .font(.caption)
            }

            HStack(spacing: 16) {
                Button("取消") {
                    path.removeLast()
                }
                .buttonStyle(.bordered)

                Button("保存") {
                    save()
                }
                .buttonStyle(.borderedProminent)
            }

            Spacer()
        }
        .padding(24)
    }

    private func save() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
              let price = Double(priceText) else {
            errorMessage = "请填写正确的名称和数字格式的价格！"
            return
        }

        if let existing = itemToEdit {
            existing.name = name
            existing.price = price
            existing.date = selectedDate
        } else {
            let newItem = GuiWuItem(name: name, price: price, date: selectedDate)
            modelContext.insert(newItem)
        }

        path.removeLast()
    }
}
