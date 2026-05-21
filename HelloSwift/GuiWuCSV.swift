import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText, .text] }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let text = String(data: data, encoding: .utf8) {
            self.text = text
        } else {
            self.text = ""
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

struct ImportedGuiWuItem {
    let name: String
    let price: Double
    let date: Date
    let createdAt: Date
}

enum GuiWuCSVError: LocalizedError {
    case invalidEncoding
    case invalidHeader

    var errorDescription: String? {
        switch self {
        case .invalidEncoding:
            "文件不是有效的 UTF-8 文本"
        case .invalidHeader:
            "CSV 表头不正确"
        }
    }
}

enum GuiWuCSV {
    static let header = "名称,价格(元),购买日期,添加时间"

    static func exportText(items: [GuiWuItem]) -> String {
        let purchaseDateFormatter = makePurchaseDateFormatter()
        let createdAtFormatter = makeCreatedAtFormatter()
        let rows = items.sorted { $0.createdAt > $1.createdAt }.map { item in
            [
                quoted(item.name),
                decimalString(item.price),
                purchaseDateFormatter.string(from: item.date),
                createdAtFormatter.string(from: item.createdAt)
            ].joined(separator: ",")
        }

        return ([header] + rows).joined(separator: "\n")
    }

    static func importedItems(from data: Data) throws -> [ImportedGuiWuItem] {
        guard let text = String(data: data, encoding: .utf8) else {
            throw GuiWuCSVError.invalidEncoding
        }

        return try importedItems(from: text)
    }

    static func importedItems(from text: String) throws -> [ImportedGuiWuItem] {
        let rows = parseRows(text)
        guard !rows.isEmpty else { throw GuiWuCSVError.invalidHeader }

        var headerRow = rows[0]
        guard !headerRow.isEmpty else { throw GuiWuCSVError.invalidHeader }
        headerRow[0] = headerRow[0].replacingOccurrences(of: "\u{feff}", with: "")
        guard headerRow == ["名称", "价格(元)", "购买日期", "添加时间"] else {
            throw GuiWuCSVError.invalidHeader
        }

        let purchaseDateFormatter = makePurchaseDateFormatter()
        let createdAtFormatter = makeCreatedAtFormatter()
        return rows.dropFirst().compactMap { row in
            guard row.count >= 4 else { return nil }

            let name = row[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let priceText = row[1].trimmingCharacters(in: .whitespacesAndNewlines)
            let purchaseDateText = row[2].trimmingCharacters(in: .whitespacesAndNewlines)
            let createdAtText = row[3].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty,
                  let price = Double(priceText),
                  let date = purchaseDateFormatter.date(from: purchaseDateText),
                  let createdAt = createdAtFormatter.date(from: createdAtText) else {
                return nil
            }

            return ImportedGuiWuItem(name: name, price: price, date: date, createdAt: createdAt)
        }
    }

    private static func quoted(_ value: String) -> String {
        "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    private static func decimalString(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.minimumFractionDigits = 1
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private static func makePurchaseDateFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        return formatter
    }

    private static func makeCreatedAtFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        formatter.isLenient = false
        return formatter
    }

    private static func parseRows(_ text: String) -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var isInsideQuotes = false
        var index = text.startIndex

        while index < text.endIndex {
            let character = text[index]

            if character == "\"" {
                let nextIndex = text.index(after: index)
                if isInsideQuotes, nextIndex < text.endIndex, text[nextIndex] == "\"" {
                    field.append("\"")
                    index = text.index(after: nextIndex)
                    continue
                }

                isInsideQuotes.toggle()
            } else if character == ",", !isInsideQuotes {
                row.append(field)
                field = ""
            } else if (character == "\n" || character == "\r"), !isInsideQuotes {
                row.append(field)
                appendRow(row, to: &rows)
                row = []
                field = ""

                let nextIndex = text.index(after: index)
                if character == "\r", nextIndex < text.endIndex, text[nextIndex] == "\n" {
                    index = text.index(after: nextIndex)
                    continue
                }
            } else {
                field.append(character)
            }

            index = text.index(after: index)
        }

        row.append(field)
        appendRow(row, to: &rows)
        return rows
    }

    private static func appendRow(_ row: [String], to rows: inout [[String]]) {
        guard row.contains(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) else {
            return
        }
        rows.append(row)
    }
}
