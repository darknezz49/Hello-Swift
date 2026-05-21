import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct StatScreen: View {
    let items: [GuiWuItem]

    @Environment(\.modelContext) private var modelContext
    @State private var selectedTab = 0
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportDocument = CSVDocument()
    @State private var toastMessage: String?

    private let tabs = ["月消费趋势", "价格占比"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topBar

                TabView(selection: $selectedTab) {
                    StatTrendTab(items: items)
                        .tag(0)

                    StatPieTab(items: items)
                        .tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .navigationTitle("统计")
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.commaSeparatedText, .plainText, .text]
            ) { result in
                handleImport(result)
            }
            .fileExporter(
                isPresented: $isExporting,
                document: exportDocument,
                contentType: .commaSeparatedText,
                defaultFilename: exportFilename
            ) { result in
                handleExport(result)
            }
            .overlay(alignment: .bottom) {
                if let toastMessage {
                    Text(toastMessage)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.thinMaterial)
                        .clipShape(Capsule())
                        .shadow(radius: 6)
                        .padding(.bottom, 18)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Picker("", selection: $selectedTab) {
                ForEach(tabs.indices, id: \.self) { index in
                    Text(tabs[index])
                        .tag(index)
                }
            }
            .pickerStyle(.segmented)

            Button("导入") {
                isImporting = true
            }
            .buttonStyle(.borderless)

            Button("导出") {
                exportDocument = CSVDocument(text: GuiWuCSV.exportText(items: items))
                isExporting = true
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "归物本数据_\(formatter.string(from: Date())).csv"
    }

    private func handleImport(_ result: Result<URL, Error>) {
        do {
            let url = try result.get()
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer {
                if hasAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            let data = try Data(contentsOf: url)
            let importedItems = try GuiWuCSV.importedItems(from: data)

            for item in importedItems {
                modelContext.insert(
                    GuiWuItem(
                        name: item.name,
                        price: item.price,
                        date: item.date,
                        createdAt: item.createdAt
                    )
                )
            }

            try modelContext.save()
            showToast("导入成功：\(importedItems.count) 条")
        } catch {
            showToast("导入失败：\(error.localizedDescription)")
        }
    }

    private func handleExport(_ result: Result<URL, Error>) {
        switch result {
        case .success:
            showToast("导出成功")
        case .failure(let error):
            showToast("导出失败：\(error.localizedDescription)")
        }
    }

    private func showToast(_ message: String) {
        withAnimation {
            toastMessage = message
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
            withAnimation {
                if toastMessage == message {
                    toastMessage = nil
                }
            }
        }
    }
}
