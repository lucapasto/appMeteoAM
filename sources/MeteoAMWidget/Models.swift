import Foundation

// MARK: - User Preferences Models

public enum WidgetSize: String, CaseIterable, Codable, Identifiable, Sendable {
    case small = "small"
    case medium = "medium"
    case large = "large"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .small: return "Piccolo"
        case .medium: return "Medio"
        case .large: return "Grande"
        }
    }

    public var dimensions: CGSize {
        switch self {
        case .small: return CGSize(width: 184, height: 184)
        case .medium: return CGSize(width: 376, height: 184)
        case .large: return CGSize(width: 376, height: 392)
        }
    }
}

public enum WindowPinMode: String, CaseIterable, Codable, Identifiable, Sendable {
    case desktop = "desktop"
    case floating = "floating"
    case normal = "normal"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .desktop: return "Sulla Scrivania"
        case .floating: return "Sempre in primo piano"
        case .normal: return "Finestra normale"
        }
    }
}

public enum WindUnit: String, CaseIterable, Codable, Identifiable, Sendable {
    case kmh = "kmh"
    case knots = "knots"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .kmh: return "km/h"
        case .knots: return "Nodi (kt)"
        }
    }
}

public struct SavedLocation: Codable, Equatable, Identifiable, Sendable {
    public var id: String { "\(name)|\(String(format: "%.4f", latitude)),\(String(format: "%.4f", longitude))" }
    public let name: String
    public let region: String?
    public let latitude: Double
    public let longitude: Double

    public init(name: String, region: String? = nil, latitude: Double, longitude: Double) {
        self.name = name
        self.region = region
        self.latitude = latitude
        self.longitude = longitude
    }

    public var displayTitle: String {
        name
    }

    public var displaySubtitle: String {
        if let region, !region.isEmpty {
            return region
        }
        return String(format: "%.2f°N, %.2f°E", latitude, longitude)
    }

    public static let rome = SavedLocation(
        name: "Roma",
        region: "Lazio",
        latitude: 41.9028,
        longitude: 12.4964
    )

    public static let presetCities: [SavedLocation] = [
        SavedLocation(name: "Roma", region: "Lazio", latitude: 41.9028, longitude: 12.4964),
        SavedLocation(name: "Milano", region: "Lombardia", latitude: 45.4642, longitude: 9.1900),
        SavedLocation(name: "Napoli", region: "Campania", latitude: 40.8518, longitude: 14.2681),
        SavedLocation(name: "Torino", region: "Piemonte", latitude: 45.0703, longitude: 7.6869),
        SavedLocation(name: "Firenze", region: "Toscana", latitude: 43.7696, longitude: 11.2558),
        SavedLocation(name: "Bologna", region: "Emilia-Romagna", latitude: 44.4949, longitude: 11.3426),
        SavedLocation(name: "Venezia", region: "Veneto", latitude: 45.4408, longitude: 12.3155),
        SavedLocation(name: "Palermo", region: "Sicilia", latitude: 38.1157, longitude: 13.3615),
        SavedLocation(name: "Bari", region: "Puglia", latitude: 41.1171, longitude: 16.8719),
        SavedLocation(name: "Cagliari", region: "Sardegna", latitude: 39.2238, longitude: 9.1217),
        SavedLocation(name: "Genova", region: "Liguria", latitude: 44.4056, longitude: 8.9463),
        SavedLocation(name: "Verona", region: "Veneto", latitude: 45.4384, longitude: 10.9916),
    ]
}

// MARK: - Weather Snapshot Models

public struct HourlyForecastItem: Codable, Equatable, Identifiable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let temperatureC: Double
    public let humidity: Double
    public let pressureHPa: Double
    public let precipitationProbability: Int
    public let windDirectionDeg: Double
    public let windCardinal: String
    public let windSpeedKnots: Double
    public let windSpeedKmh: Double
    public let iconCode: String

    public init(
        date: Date,
        temperatureC: Double,
        humidity: Double,
        pressureHPa: Double,
        precipitationProbability: Int,
        windDirectionDeg: Double,
        windCardinal: String,
        windSpeedKnots: Double,
        windSpeedKmh: Double,
        iconCode: String
    ) {
        self.date = date
        self.temperatureC = temperatureC
        self.humidity = humidity
        self.pressureHPa = pressureHPa
        self.precipitationProbability = precipitationProbability
        self.windDirectionDeg = windDirectionDeg
        self.windCardinal = windCardinal
        self.windSpeedKnots = windSpeedKnots
        self.windSpeedKmh = windSpeedKmh
        self.iconCode = iconCode
    }

    public func formattedWind(unit: WindUnit) -> String {
        switch unit {
        case .kmh:
            return "\(Int(windSpeedKmh.rounded())) km/h"
        case .knots:
            return "\(Int(windSpeedKnots.rounded())) kt"
        }
    }
}

public struct DailyForecastItem: Codable, Equatable, Identifiable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let minC: Double
    public let maxC: Double
    public let iconCode: String
    public let maxPrecipitationProbability: Int?

    public init(
        date: Date,
        minC: Double,
        maxC: Double,
        iconCode: String,
        maxPrecipitationProbability: Int? = nil
    ) {
        self.date = date
        self.minC = minC
        self.maxC = maxC
        self.iconCode = iconCode
        self.maxPrecipitationProbability = maxPrecipitationProbability
    }
}

public struct WeatherSnapshot: Codable, Equatable, Sendable {
    public let location: SavedLocation
    public let fetchedAt: Date
    public let elevationMeters: Int?
    public let timezoneId: String
    public let models: [String: String]
    public let current: HourlyForecastItem
    public let hourly: [HourlyForecastItem]
    public let daily: [DailyForecastItem]

    public var todayDaily: DailyForecastItem? {
        daily.first
    }

    public var modelsSummary: String {
        let keys = ["icon_it", "ecmwf"].compactMap { key -> String? in
            guard let run = models[key] else { return nil }
            let label = key == "icon_it" ? "ICON-IT" : "ECMWF"
            if run.count >= 10 {
                let hour = String(run.suffix(2))
                return "\(label) \(hour)Z"
            }
            return label
        }
        return keys.isEmpty ? "MeteoAM" : keys.joined(separator: " · ")
    }
}

// MARK: - MeteoAM Icon Mapping (Servizio Meteorologico Aeronautica Militare)

public struct MeteoAMCondition: Sendable {
    public let label: String
    public let sfSymbol: String
    public let isNight: Bool
    public let palette: SkyPalette

    public enum SkyPalette: Sendable {
        case clearDay
        case clearNight
        case partlyCloudyDay
        case partlyCloudyNight
        case cloudy
        case rainy
        case thunderstorm
        case snowy
        case foggy
    }

    public static func from(iconCode: String) -> MeteoAMCondition {
        let code = iconCode.trimmingCharacters(in: .whitespacesAndNewlines)
        switch code {
        case "01":
            return .init(label: "Sereno", sfSymbol: "sun.max.fill", isNight: false, palette: .clearDay)
        case "02":
            return .init(label: "Parz. velato", sfSymbol: "sun.max.fill", isNight: false, palette: .clearDay)
        case "03":
            return .init(label: "Velato", sfSymbol: "sun.haze.fill", isNight: false, palette: .partlyCloudyDay)
        case "04":
            return .init(label: "Poco nuvoloso", sfSymbol: "cloud.sun.fill", isNight: false, palette: .partlyCloudyDay)
        case "05":
            return .init(label: "Molto nuvoloso", sfSymbol: "cloud.fill", isNight: false, palette: .cloudy)
        case "06":
            return .init(label: "Coperto", sfSymbol: "smoke.fill", isNight: false, palette: .cloudy)
        case "07":
            return .init(label: "Nuvoloso", sfSymbol: "cloud.fill", isNight: false, palette: .cloudy)
        case "08":
            return .init(label: "Pioggia debole", sfSymbol: "cloud.drizzle.fill", isNight: false, palette: .rainy)
        case "09":
            return .init(label: "Pioggia forte", sfSymbol: "cloud.heavyrain.fill", isNight: false, palette: .rainy)
        case "10":
            return .init(label: "Temporale", sfSymbol: "cloud.bolt.rain.fill", isNight: false, palette: .thunderstorm)
        case "11":
            return .init(label: "Pioggia e neve", sfSymbol: "cloud.sleet.fill", isNight: false, palette: .snowy)
        case "12":
            return .init(label: "Pioggia gelata", sfSymbol: "cloud.hail.fill", isNight: false, palette: .snowy)
        case "13":
            return .init(label: "Foschia", sfSymbol: "cloud.fog.fill", isNight: false, palette: .foggy)
        case "14":
            return .init(label: "Nebbia", sfSymbol: "cloud.fog.fill", isNight: false, palette: .foggy)
        case "15":
            return .init(label: "Rovesci / Grandine", sfSymbol: "cloud.hail.fill", isNight: false, palette: .rainy)
        case "16":
            return .init(label: "Neve", sfSymbol: "cloud.snow.fill", isNight: false, palette: .snowy)
        case "17":
            return .init(label: "Vento forte", sfSymbol: "tornado", isNight: false, palette: .thunderstorm)
        case "18":
            return .init(label: "Fumo / Foschia", sfSymbol: "smoke.fill", isNight: false, palette: .foggy)
        case "19":
            return .init(label: "Sabbia / Polvere", sfSymbol: "sun.dust.fill", isNight: false, palette: .foggy)
        case "31":
            return .init(label: "Sereno", sfSymbol: "moon.stars.fill", isNight: true, palette: .clearNight)
        case "32":
            return .init(label: "Parz. velato", sfSymbol: "moon.stars.fill", isNight: true, palette: .clearNight)
        case "33":
            return .init(label: "Velato", sfSymbol: "moon.haze.fill", isNight: true, palette: .partlyCloudyNight)
        case "34":
            return .init(label: "Poco nuvoloso", sfSymbol: "cloud.moon.fill", isNight: true, palette: .partlyCloudyNight)
        case "35":
            return .init(label: "Molto nuvoloso", sfSymbol: "cloud.fill", isNight: true, palette: .cloudy)
        case "36":
            return .init(label: "Foschia", sfSymbol: "cloud.fog.fill", isNight: true, palette: .foggy)
        default:
            return .init(label: "Variabile", sfSymbol: "cloud.sun.fill", isNight: false, palette: .partlyCloudyDay)
        }
    }
}

// MARK: - Raw MeteoAM API Decoding

struct MeteoAMRawResponse: Decodable {
    let timeseries: [String]
    let paramlist: [String]
    let extrainfo: ExtraInfo
    let datasets: [String: [String: [String: JSONScalar]]]

    struct ExtraInfo: Decodable {
        let elapsed: Double?
        let models: [String: String]?
        let elevation: Double?
        let timezone: String?
        let stats: [DayStat]
    }

    struct DayStat: Decodable {
        let localDate: String
        let maxCelsius: JSONScalar
        let minCelsius: JSONScalar
        let icon: JSONScalar
    }
}

enum JSONScalar: Decodable {
    case number(Double)
    case string(String)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let num = try? container.decode(Double.self) {
            self = .number(num)
        } else if let str = try? container.decode(String.self) {
            self = .string(str)
        } else {
            self = .null
        }
    }

    var doubleValue: Double? {
        switch self {
        case .number(let n):
            return n
        case .string(let s):
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == "-" || trimmed.isEmpty { return nil }
            return Double(trimmed)
        case .null:
            return nil
        }
    }

    var stringValue: String? {
        switch self {
        case .string(let s):
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return (trimmed == "-" || trimmed.isEmpty) ? nil : trimmed
        case .number(let n):
            return String(format: "%02d", Int(n.rounded()))
        case .null:
            return nil
        }
    }
}
