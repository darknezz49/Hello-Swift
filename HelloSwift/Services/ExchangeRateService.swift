import Foundation

nonisolated struct ExchangeRateFetchResult: Sendable {
    let ratesToCNY: [String: Double]
    let source: String
    let fetchedAt: Date
}

enum ExchangeRateServiceError: LocalizedError {
    case allSourcesFailed

    var errorDescription: String? {
        switch self {
        case .allSourcesFailed:
            return "汇率联网更新失败，请检查网络连接后重试"
        }
    }
}

/// Fetches daily CNY-based exchange rates from reliable zero-key public HTTPS endpoints
/// (ExchangeRate-API Open Access with ECB Frankfurter automatic fallback).
nonisolated enum ExchangeRateService {
    private static let trackedCodes = ["USD", "JPY", "EUR", "HKD", "GBP"]

    @MainActor
    static func refreshDailyIfNeeded() async -> Bool {
        let prefs = AppPreferences.shared
        guard prefs.needsDailyRateRefresh else { return false }
        do {
            let result = try await fetchLatestRates()
            prefs.applyLiveRates(result.ratesToCNY, source: result.source, at: result.fetchedAt)
            return true
        } catch {
            return false
        }
    }

    @MainActor
    static func forceRefresh() async throws -> ExchangeRateFetchResult {
        let result = try await fetchLatestRates()
        AppPreferences.shared.applyLiveRates(
            result.ratesToCNY,
            source: result.source,
            at: result.fetchedAt,
            clearManualOverrides: true
        )
        return result
    }

    static func fetchLatestRates() async throws -> ExchangeRateFetchResult {
        if let primary = try? await fetchFromOpenERAPI(), !primary.ratesToCNY.isEmpty {
            return primary
        }
        if let fallback = try? await fetchFromFrankfurter(), !fallback.ratesToCNY.isEmpty {
            return fallback
        }
        throw ExchangeRateServiceError.allSourcesFailed
    }

    // MARK: - Providers

    private static func fetchFromOpenERAPI() async throws -> ExchangeRateFetchResult {
        guard let url = URL(string: "https://open.er-api.com/v6/latest/CNY") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        struct Payload: Decodable {
            let result: String?
            let rates: [String: Double]?
        }

        let decoded = try JSONDecoder().decode(Payload.self, from: data)
        guard let rawRates = decoded.rates else {
            throw URLError(.cannotParseResponse)
        }

        let converted = convertRatesPerCNYToCNYPerForeign(rawRates)
        return ExchangeRateFetchResult(
            ratesToCNY: converted,
            source: "ExchangeRate-API",
            fetchedAt: Date()
        )
    }

    private static func fetchFromFrankfurter() async throws -> ExchangeRateFetchResult {
        let symbols = trackedCodes.joined(separator: ",")
        guard let url = URL(string: "https://api.frankfurter.dev/v1/latest?base=CNY&symbols=\(symbols)") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        struct Payload: Decodable {
            let rates: [String: Double]?
        }

        let decoded = try JSONDecoder().decode(Payload.self, from: data)
        guard let rawRates = decoded.rates else {
            throw URLError(.cannotParseResponse)
        }

        let converted = convertRatesPerCNYToCNYPerForeign(rawRates)
        return ExchangeRateFetchResult(
            ratesToCNY: converted,
            source: "ECB Frankfurter",
            fetchedAt: Date()
        )
    }

    /// APIs with base=CNY return "1 CNY = X Foreign". We invert to "1 Foreign = (1/X) CNY".
    private static func convertRatesPerCNYToCNYPerForeign(_ rawRates: [String: Double]) -> [String: Double] {
        var result: [String: Double] = [:]
        for code in trackedCodes {
            if let perCNY = rawRates[code], perCNY > 0 {
                let cnyPerForeign = 1.0 / perCNY
                result[code] = (cnyPerForeign * 10_000.0).rounded() / 10_000.0
            }
        }
        return result
    }
}
