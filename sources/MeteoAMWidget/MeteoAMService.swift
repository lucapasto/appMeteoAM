import Foundation

public enum MeteoAMError: LocalizedError, Sendable {
    case invalidURL
    case badHTTPStatus(Int)
    case emptyPayload
    case network(String)

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "URL MeteoAM non valido."
        case .badHTTPStatus(let code):
            return "Risposta HTTP \(code) dal servizio MeteoAM."
        case .emptyPayload:
            return "Dati meteo non disponibili per questa località."
        case .network(let msg):
            return "Connessione assente: \(msg)"
        }
    }
}

public struct MeteoAMService: Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchWeather(for location: SavedLocation) async throws -> WeatherSnapshot {
        let latStr = String(format: "%.4f", location.latitude)
        let lonStr = String(format: "%.4f", location.longitude)
        guard let url = URL(string: "https://api.meteoam.it/deda-meteograms/api/GetMeteogram/preset1/\(latStr),\(lonStr)") else {
            throw MeteoAMError.invalidURL
        }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("MeteoAMWidget-macOS/1.0", forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw MeteoAMError.network(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw MeteoAMError.badHTTPStatus(http.statusCode)
        }

        return try Self.parse(data: data, location: location, now: Date())
    }

    public static func parse(data: Data, location: SavedLocation, now: Date = Date()) throws -> WeatherSnapshot {
        let raw = try JSONDecoder().decode(MeteoAMRawResponse.self, from: data)
        guard let dataset = raw.datasets["0"], !raw.timeseries.isEmpty else {
            throw MeteoAMError.emptyPayload
        }

        var paramIndex: [String: String] = [:]
        for (idx, name) in raw.paramlist.enumerated() {
            paramIndex[name] = String(idx)
        }

        func value(for param: String, at timeIndex: Int) -> JSONScalar? {
            guard let pIdx = paramIndex[param] else { return nil }
            return dataset[pIdx]?[String(timeIndex)]
        }

        let tz = TimeZone(identifier: raw.extrainfo.timezone ?? "Europe/Rome") ?? TimeZone(identifier: "Europe/Rome") ?? .current

        let isoUTC = ISO8601DateFormatter()
        isoUTC.formatOptions = [.withInternetDateTime]

        let isoUTCFrac = ISO8601DateFormatter()
        isoUTCFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        func parseISODate(_ string: String) -> Date? {
            isoUTC.date(from: string) ?? isoUTCFrac.date(from: string)
        }

        var allHourly: [HourlyForecastItem] = []
        allHourly.reserveCapacity(raw.timeseries.count)

        for (tIdx, ts) in raw.timeseries.enumerated() {
            guard let date = parseISODate(ts) else { continue }
            guard let temp = value(for: "2t", at: tIdx)?.doubleValue else { continue }
            let humidity = value(for: "r", at: tIdx)?.doubleValue ?? 0
            let pressure = value(for: "pmsl", at: tIdx)?.doubleValue ?? 1013
            let precipProb = Int((value(for: "tpp", at: tIdx)?.doubleValue ?? 0).rounded())
            let wdir = value(for: "wdir", at: tIdx)?.doubleValue ?? 0
            let wcar = value(for: "wcar", at: tIdx)?.stringValue ?? cardinalDirection(from: wdir)
            let wspdKt = value(for: "wspd", at: tIdx)?.doubleValue ?? 0
            let wkmh = value(for: "wkmh", at: tIdx)?.doubleValue ?? (wspdKt * 1.852)
            let icon = value(for: "icon", at: tIdx)?.stringValue ?? "04"

            allHourly.append(
                HourlyForecastItem(
                    date: date,
                    temperatureC: temp,
                    humidity: humidity,
                    pressureHPa: pressure,
                    precipitationProbability: max(0, min(100, precipProb)),
                    windDirectionDeg: wdir,
                    windCardinal: wcar,
                    windSpeedKnots: wspdKt,
                    windSpeedKmh: wkmh,
                    iconCode: icon
                )
            )
        }

        guard !allHourly.isEmpty else {
            throw MeteoAMError.emptyPayload
        }

        // Select the most recent forecast slot <= now (or earliest future slot if all are ahead).
        let currentItem = allHourly.last(where: { $0.date <= now }) ?? allHourly[0]

        // Future hourly items starting at the next hour (or including current if right on the hour).
        let upcomingHourly = allHourly.filter { $0.date >= now.addingTimeInterval(-1800) }
        let hourlySeries = upcomingHourly.isEmpty ? allHourly : upcomingHourly

        // Group max precipitation probability by local day string (yyyy-MM-dd)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz

        var maxPrecipByDay: [Date: Int] = [:]
        for item in allHourly {
            let dayStart = calendar.startOfDay(for: item.date)
            let prev = maxPrecipByDay[dayStart] ?? 0
            if item.precipitationProbability > prev {
                maxPrecipByDay[dayStart] = item.precipitationProbability
            }
        }

        // Build daily forecast from extrainfo.stats, skipping sentinel "-" days
        var daily: [DailyForecastItem] = []
        let todayStart = calendar.startOfDay(for: now)

        for stat in raw.extrainfo.stats {
            guard let date = parseISODate(stat.localDate) else { continue }
            let dayStart = calendar.startOfDay(for: date)
            guard dayStart >= todayStart else { continue }

            guard let maxC = stat.maxCelsius.doubleValue,
                  let minC = stat.minCelsius.doubleValue else {
                continue
            }
            let icon = stat.icon.stringValue ?? "04"
            let maxPop = maxPrecipByDay[dayStart]

            daily.append(
                DailyForecastItem(
                    date: dayStart,
                    minC: minC,
                    maxC: maxC,
                    iconCode: icon,
                    maxPrecipitationProbability: maxPop
                )
            )
        }

        return WeatherSnapshot(
            location: location,
            fetchedAt: now,
            elevationMeters: raw.extrainfo.elevation.map { Int($0.rounded()) },
            timezoneId: tz.identifier,
            models: raw.extrainfo.models ?? [:],
            current: currentItem,
            hourly: hourlySeries,
            daily: daily
        )
    }

    private static func cardinalDirection(from degrees: Double) -> String {
        let directions = ["N", "N-NE", "NE", "E-NE", "E", "E-SE", "SE", "S-SE", "S", "S-SW", "SW", "W-SW", "W", "W-NW", "NW", "N-NW"]
        let normalized = degrees.truncatingRemainder(dividingBy: 360)
        let positive = normalized < 0 ? normalized + 360 : normalized
        let index = Int((positive / 22.5).rounded()) % 16
        return directions[index]
    }
}

// MARK: - City Search (Geocoding -> lat/lon for MeteoAM)

public struct GeocodingService: Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    private struct Response: Decodable {
        let results: [Place]?
    }

    private struct Place: Decodable {
        let name: String
        let admin1: String?
        let country: String?
        let country_code: String?
        let latitude: Double
        let longitude: Double
    }

    public func search(query: String) async throws -> [SavedLocation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return [] }

        var components = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")
        components?.queryItems = [
            URLQueryItem(name: "name", value: trimmed),
            URLQueryItem(name: "count", value: "8"),
            URLQueryItem(name: "language", value: "it"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components?.url else { return [] }

        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            return []
        }

        let decoded = try JSONDecoder().decode(Response.self, from: data)
        let places = decoded.results ?? []

        // Prefer Italian places first while keeping international matches available
        let sorted = places.sorted { lhs, rhs in
            let lIT = lhs.country_code == "IT"
            let rIT = rhs.country_code == "IT"
            if lIT != rIT { return lIT }
            return false
        }

        return sorted.map { place in
            let subtitle: String?
            if place.country_code == "IT" {
                subtitle = place.admin1 ?? "Italia"
            } else {
                subtitle = [place.admin1, place.country].compactMap { $0 }.joined(separator: ", ")
            }
            return SavedLocation(
                name: place.name,
                region: subtitle,
                latitude: place.latitude,
                longitude: place.longitude
            )
        }
    }
}
