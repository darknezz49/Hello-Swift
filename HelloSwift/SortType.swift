enum SortType: String, CaseIterable {
    case defaultSort
    case priceAsc
    case priceDesc
    case timeAsc
    case timeDesc

    var title: String {
        switch self {
        case .defaultSort: "默认顺序 (最新添加)"
        case .priceAsc:    "价格 (由低到高)"
        case .priceDesc:   "价格 (由高到低)"
        case .timeAsc:     "陪伴时长 (由短到长)"
        case .timeDesc:    "陪伴时长 (由长到短)"
        }
    }
}
