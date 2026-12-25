import Foundation

nonisolated struct CloudGuiWuRecord: Sendable {
    let id: String
    let name: String
    let price: Double
    let dateISO: String
    let createdAtMillis: Int64
    let category: String
    let imagePath: String
    let latitude: Double
    let longitude: Double
    let locationName: String

    // Extended iOS fields (optional on restore for full Android compatibility)
    let statusRaw: String
    let resalePrice: Double
    let retiredDateISO: String
    let targetDailyCost: Double
    let warrantyEndDateISO: String
    let maintenanceIntervalDays: Int
    let lastMaintenanceDateISO: String
    let currencyCode: String
    let exchangeRate: Double

    @MainActor
    init(from item: GuiWuItem) {
        self.id = item.id
        self.name = item.name
        self.price = item.price
        self.dateISO = GuiWuItem.isoDateString(from: item.date)
        self.createdAtMillis = Int64(item.createdAt.timeIntervalSince1970 * 1000.0)
        self.category = item.displayCategory
        self.imagePath = item.imagePath
        self.latitude = item.latitude
        self.longitude = item.longitude
        self.locationName = item.locationName
        self.statusRaw = item.status.rawValue
        self.resalePrice = item.resalePrice
        self.retiredDateISO = item.retiredDate.map { GuiWuItem.isoDateString(from: $0) } ?? ""
        self.targetDailyCost = item.targetDailyCost
        self.warrantyEndDateISO = item.warrantyEndDate.map { GuiWuItem.isoDateString(from: $0) } ?? ""
        self.maintenanceIntervalDays = item.maintenanceIntervalDays
        self.lastMaintenanceDateISO = item.lastMaintenanceDate.map { GuiWuItem.isoDateString(from: $0) } ?? ""
        self.currencyCode = item.currencyCode
        self.exchangeRate = item.effectiveExchangeRate
    }

    init(
        id: String,
        name: String,
        price: Double,
        dateISO: String,
        createdAtMillis: Int64,
        category: String,
        imagePath: String,
        latitude: Double,
        longitude: Double,
        locationName: String,
        statusRaw: String = ItemStatus.active.rawValue,
        resalePrice: Double = 0.0,
        retiredDateISO: String = "",
        targetDailyCost: Double = 0.0,
        warrantyEndDateISO: String = "",
        maintenanceIntervalDays: Int = 0,
        lastMaintenanceDateISO: String = "",
        currencyCode: String = GuiWuCurrency.cny.rawValue,
        exchangeRate: Double = 1.0
    ) {
        self.id = id
        self.name = name
        self.price = price
        self.dateISO = dateISO
        self.createdAtMillis = createdAtMillis
        self.category = category
        self.imagePath = imagePath
        self.latitude = latitude
        self.longitude = longitude
        self.locationName = locationName
        self.statusRaw = statusRaw
        self.resalePrice = resalePrice
        self.retiredDateISO = retiredDateISO
        self.targetDailyCost = targetDailyCost
        self.warrantyEndDateISO = warrantyEndDateISO
        self.maintenanceIntervalDays = maintenanceIntervalDays
        self.lastMaintenanceDateISO = lastMaintenanceDateISO
        self.currencyCode = currencyCode
        self.exchangeRate = exchangeRate
    }

    @MainActor
    func toGuiWuItem() -> GuiWuItem {
        let parsedDate = GuiWuItem.date(fromISO: dateISO) ?? Date()
        let createdDate = Date(timeIntervalSince1970: Double(createdAtMillis) / 1000.0)
        return GuiWuItem(
            id: id,
            name: name,
            price: price,
            date: parsedDate,
            createdAt: createdDate,
            category: category,
            imagePath: imagePath,
            latitude: latitude,
            longitude: longitude,
            locationName: locationName,
            status: ItemStatus(rawValue: statusRaw) ?? .active,
            resalePrice: resalePrice,
            retiredDate: retiredDateISO.isEmpty ? nil : GuiWuItem.date(fromISO: retiredDateISO),
            targetDailyCost: targetDailyCost,
            warrantyEndDate: warrantyEndDateISO.isEmpty ? nil : GuiWuItem.date(fromISO: warrantyEndDateISO),
            maintenanceIntervalDays: maintenanceIntervalDays,
            lastMaintenanceDate: lastMaintenanceDateISO.isEmpty ? nil : GuiWuItem.date(fromISO: lastMaintenanceDateISO),
            currencyCode: currencyCode.isEmpty ? GuiWuCurrency.cny.rawValue : currencyCode,
            exchangeRate: exchangeRate > 0 ? exchangeRate : 1.0
        )
    }
}

enum FirestoreSyncError: LocalizedError {
    case invalidURL
    case httpError(statusCode: Int, message: String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "云端服务地址无效"
        case .httpError(let code, let message):
            return "云端请求失败 (HTTP \(code)): \(message)"
        case .invalidResponse:
            return "云端返回数据格式异常"
        }
    }
}

/// Syncs items with the Firebase Firestore collection (`guiwuben` / `items`) via REST API,
/// preserving full field compatibility with the Android app while backing up extended iOS metadata.
nonisolated struct FirestoreSync: Sendable {
    private let projectID = "guiwuben"
    private let collection = "items"

    private var baseCollectionURL: String {
        "https://firestore.googleapis.com/v1/projects/\(projectID)/databases/(default)/documents/\(collection)"
    }

    func uploadItem(_ record: CloudGuiWuRecord) async throws {
        guard let encodedID = record.id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(baseCollectionURL)/\(encodedID)")
        else {
            throw FirestoreSyncError.invalidURL
        }

        let payload: [String: Any] = [
            "fields": [
                "id": ["stringValue": record.id],
                "name": ["stringValue": record.name],
                "price": ["doubleValue": record.price],
                "date": ["stringValue": record.dateISO],
                "createdAt": ["integerValue": String(record.createdAtMillis)],
                "category": ["stringValue": record.category],
                "imagePath": ["stringValue": record.imagePath],
                "latitude": ["doubleValue": record.latitude],
                "longitude": ["doubleValue": record.longitude],
                "locationName": ["stringValue": record.locationName],
                "status": ["stringValue": record.statusRaw],
                "resalePrice": ["doubleValue": record.resalePrice],
                "retiredDate": ["stringValue": record.retiredDateISO],
                "targetDailyCost": ["doubleValue": record.targetDailyCost],
                "warrantyEndDate": ["stringValue": record.warrantyEndDateISO],
                "maintenanceIntervalDays": ["integerValue": String(record.maintenanceIntervalDays)],
                "lastMaintenanceDate": ["stringValue": record.lastMaintenanceDateISO],
                "currencyCode": ["stringValue": record.currencyCode],
                "exchangeRate": ["doubleValue": record.exchangeRate]
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.timeoutInterval = 20
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    func deleteItem(id: String) async throws {
        guard let encodedID = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(baseCollectionURL)/\(encodedID)")
        else {
            throw FirestoreSyncError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response: response, data: data)
    }

    func backupAllItems(_ records: [CloudGuiWuRecord]) async throws {
        for record in records {
            try await uploadItem(record)
        }
    }

    func restoreAllItems() async throws -> [CloudGuiWuRecord] {
        var records: [CloudGuiWuRecord] = []
        var nextPageToken: String? = nil

        repeat {
            var components = URLComponents(string: baseCollectionURL)
            var queryItems = [URLQueryItem(name: "pageSize", value: "200")]
            if let token = nextPageToken, !token.isEmpty {
                queryItems.append(URLQueryItem(name: "pageToken", value: token))
            }
            components?.queryItems = queryItems

            guard let url = components?.url else {
                throw FirestoreSyncError.invalidURL
            }

            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 20

            let (data, response) = try await URLSession.shared.data(for: request)
            try validate(response: response, data: data)

            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                throw FirestoreSyncError.invalidResponse
            }

            if let documents = json["documents"] as? [[String: Any]] {
                for document in documents {
                    if let record = parseDocument(document) {
                        records.append(record)
                    }
                }
            }

            nextPageToken = json["nextPageToken"] as? String
        } while nextPageToken != nil

        return records
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw FirestoreSyncError.invalidResponse
        }
        guard (200...299).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            throw FirestoreSyncError.httpError(
                statusCode: http.statusCode,
                message: (message?.isEmpty == false ? message! : HTTPURLResponse.localizedString(forStatusCode: http.statusCode))
            )
        }
    }

    private func parseDocument(_ doc: [String: Any]) -> CloudGuiWuRecord? {
        guard let fields = doc["fields"] as? [String: Any] else { return nil }
        guard let id = stringField("id", in: fields), !id.isEmpty else { return nil }

        return CloudGuiWuRecord(
            id: id,
            name: stringField("name", in: fields) ?? "",
            price: doubleField("price", in: fields) ?? 0.0,
            dateISO: stringField("date", in: fields) ?? "2000-01-01",
            createdAtMillis: int64Field("createdAt", in: fields) ?? Int64(Date().timeIntervalSince1970 * 1000.0),
            category: stringField("category", in: fields) ?? "其他",
            imagePath: stringField("imagePath", in: fields) ?? "",
            latitude: doubleField("latitude", in: fields) ?? 0.0,
            longitude: doubleField("longitude", in: fields) ?? 0.0,
            locationName: stringField("locationName", in: fields) ?? "",
            statusRaw: stringField("status", in: fields) ?? ItemStatus.active.rawValue,
            resalePrice: doubleField("resalePrice", in: fields) ?? 0.0,
            retiredDateISO: stringField("retiredDate", in: fields) ?? "",
            targetDailyCost: doubleField("targetDailyCost", in: fields) ?? 0.0,
            warrantyEndDateISO: stringField("warrantyEndDate", in: fields) ?? "",
            maintenanceIntervalDays: Int(int64Field("maintenanceIntervalDays", in: fields) ?? 0),
            lastMaintenanceDateISO: stringField("lastMaintenanceDate", in: fields) ?? "",
            currencyCode: stringField("currencyCode", in: fields) ?? GuiWuCurrency.cny.rawValue,
            exchangeRate: doubleField("exchangeRate", in: fields) ?? 1.0
        )
    }

    private func stringField(_ key: String, in fields: [String: Any]) -> String? {
        (fields[key] as? [String: Any])?["stringValue"] as? String
    }

    private func doubleField(_ key: String, in fields: [String: Any]) -> Double? {
        guard let container = fields[key] as? [String: Any] else { return nil }
        if let value = container["doubleValue"] as? Double { return value }
        if let value = container["doubleValue"] as? NSNumber { return value.doubleValue }
        if let rawInt = container["integerValue"] as? String, let value = Double(rawInt) { return value }
        return nil
    }

    private func int64Field(_ key: String, in fields: [String: Any]) -> Int64? {
        guard let container = fields[key] as? [String: Any] else { return nil }
        if let raw = container["integerValue"] as? String, let value = Int64(raw) { return value }
        if let value = container["integerValue"] as? Int64 { return value }
        if let value = container["doubleValue"] as? Double { return Int64(value) }
        return nil
    }
}
