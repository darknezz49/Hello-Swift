import Foundation
import SwiftUI
import UniformTypeIdentifiers

enum GuiWuCSV {
    static let header = "名称,价格(元),购买日期,添加时间"

    static func defaultFilename(for date: Date = Date()) -> String {
        "归物本数据_\(GuiWuItem.isoDateString(from: date)).csv"
    }

    static func build(from items: [GuiWuItem]) -> String {
        let dateTimeFormatter = makeDateTimeFormatter()
        var lines: [String] = [header]
        lines.reserveCapacity(items.count + 1)

        for item in items {
            let escapedName = item.name.replacingOccurrences(of: "\"", with: "\"\"")
            let purchaseDate = GuiWuItem.isoDateString(from: item.date)
            let createdAt = dateTimeFormatter.string(from: item.createdAt)
            lines.append("\"\(escapedName)\",\(item.price),\(purchaseDate),\(createdAt)")
        }

        return lines.joined(separator: "\n") + "\n"
    }

    static func parse(_ content: String) -> [GuiWuItem] {
        let normalized = content.replacingOccurrences(of: "\u{FEFF}", with: "")
        let lines = normalized
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard let first = lines.first, first == header else {
            return []
        }

        let dateTimeFormatter = makeDateTimeFormatter()
        var results: [GuiWuItem] = []

        for line in lines.dropFirst() {
            let parts = parseCSVLine(line)
            guard parts.count >= 3 else { continue }

            let name = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let priceString = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            let dateString = parts[2].trimmingCharacters(in: .whitespacesAndNewlines)

            guard !name.isEmpty,
                  let price = Double(priceString),
                  let purchaseDate = GuiWuItem.date(fromISO: dateString)
            else {
                continue
            }

            let createdAt: Date
            if parts.count >= 4 {
                let rawCreatedAt = parts[3].trimmingCharacters(in: .whitespacesAndNewlines)
                createdAt = dateTimeFormatter.date(from: rawCreatedAt) ?? Date()
            } else {
                createdAt = Date()
            }

            results.append(
                GuiWuItem(
                    id: UUID().uuidString,
                    name: name,
                    price: price,
                    date: purchaseDate,
                    createdAt: createdAt
                )
            )
        }

        return results
    }

    private static func parseCSVLine(_ line: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var inQuotes = false
        let chars = Array(line)
        var index = 0

        while index < chars.count {
            let ch = chars[index]
            if ch == "\"" {
                if inQuotes, index + 1 < chars.count, chars[index + 1] == "\"" {
                    current.append("\"")
                    index += 1
                } else {
                    inQuotes.toggle()
                }
            } else if ch == ",", !inQuotes {
                parts.append(current)
                current.removeAll(keepingCapacity: true)
            } else {
                current.append(ch)
            }
            index += 1
        }

        parts.append(current)
        return parts
    }

    private static func makeDateTimeFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }
}

nonisolated struct GuiWuCSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText, .plainText] }

    var content: String

    init(content: String = "") {
        self.content = content
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8)
        else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.content = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(content.utf8))
    }
}
