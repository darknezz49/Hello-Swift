import SwiftData
import Foundation

@Model
class GuiWuItem {
    var id: String
    var name: String
    var price: Double
    var date: Date
    var createdAt: Date = Date()

    init(name: String, price: Double, date: Date, createdAt: Date = Date()) {
        self.id = UUID().uuidString
        self.name = name
        self.price = price
        self.date = date
        self.createdAt = createdAt
    }
}
