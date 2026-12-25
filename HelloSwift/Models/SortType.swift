import Foundation

enum SortType: String, CaseIterable, Identifiable {
    case `default` = "默认顺序 (最新添加)"
    case priceAsc = "价格 (由低到高)"
    case priceDesc = "价格 (由高到低)"
    case timeAsc = "陪伴时长 (由短到长)"
    case timeDesc = "陪伴时长 (由长到短)"

    var id: String { rawValue }
    var title: String { rawValue }

    var symbolName: String {
        switch self {
        case .default: return "clock.arrow.trianglehead.counterclockwise.rotate.90"
        case .priceAsc: return "arrow.up.right"
        case .priceDesc: return "arrow.down.right"
        case .timeAsc: return "hourglass.bottomhalf.filled"
        case .timeDesc: return "hourglass.tophalf.filled"
        }
    }
}
