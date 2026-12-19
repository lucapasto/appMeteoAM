import SwiftUI

enum MeteoTheme {
    static func backgroundGradient(for palette: MeteoAMCondition.SkyPalette) -> LinearGradient {
        let colors: [Color]
        switch palette {
        case .clearDay:
            colors = [
                Color(red: 0.11, green: 0.42, blue: 0.78),
                Color(red: 0.24, green: 0.60, blue: 0.90),
                Color(red: 0.13, green: 0.34, blue: 0.66),
            ]
        case .clearNight:
            colors = [
                Color(red: 0.05, green: 0.09, blue: 0.22),
                Color(red: 0.10, green: 0.18, blue: 0.38),
                Color(red: 0.06, green: 0.10, blue: 0.25),
            ]
        case .partlyCloudyDay:
            colors = [
                Color(red: 0.18, green: 0.40, blue: 0.66),
                Color(red: 0.31, green: 0.54, blue: 0.76),
                Color(red: 0.16, green: 0.30, blue: 0.50),
            ]
        case .partlyCloudyNight:
            colors = [
                Color(red: 0.08, green: 0.13, blue: 0.26),
                Color(red: 0.16, green: 0.23, blue: 0.38),
                Color(red: 0.09, green: 0.13, blue: 0.24),
            ]
        case .cloudy:
            colors = [
                Color(red: 0.22, green: 0.29, blue: 0.38),
                Color(red: 0.33, green: 0.40, blue: 0.49),
                Color(red: 0.19, green: 0.24, blue: 0.32),
            ]
        case .rainy:
            colors = [
                Color(red: 0.13, green: 0.22, blue: 0.34),
                Color(red: 0.18, green: 0.31, blue: 0.45),
                Color(red: 0.10, green: 0.17, blue: 0.28),
            ]
        case .thunderstorm:
            colors = [
                Color(red: 0.10, green: 0.13, blue: 0.24),
                Color(red: 0.20, green: 0.22, blue: 0.38),
                Color(red: 0.08, green: 0.10, blue: 0.20),
            ]
        case .snowy:
            colors = [
                Color(red: 0.33, green: 0.44, blue: 0.58),
                Color(red: 0.46, green: 0.57, blue: 0.70),
                Color(red: 0.25, green: 0.35, blue: 0.48),
            ]
        case .foggy:
            colors = [
                Color(red: 0.28, green: 0.33, blue: 0.38),
                Color(red: 0.41, green: 0.46, blue: 0.50),
                Color(red: 0.24, green: 0.28, blue: 0.33),
            ]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let amGold = Color(red: 0.96, green: 0.78, blue: 0.28)
    static let rainBlue = Color(red: 0.45, green: 0.80, blue: 1.0)

    static func temperatureBarColor(for celsius: Double) -> Color {
        switch celsius {
        case ..<4: return Color(red: 0.34, green: 0.68, blue: 1.0)
        case 4..<12: return Color(red: 0.36, green: 0.84, blue: 0.85)
        case 12..<20: return Color(red: 0.96, green: 0.82, blue: 0.34)
        case 20..<28: return Color(red: 0.98, green: 0.58, blue: 0.25)
        default: return Color(red: 0.96, green: 0.32, blue: 0.28)
        }
    }

    static let hourFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = "HH"
        return f
    }()

    static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = "HH:mm"
        return f
    }()

    static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "it_IT")
        f.dateFormat = "EEE"
        return f
    }()
}
