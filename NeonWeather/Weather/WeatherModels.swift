import Foundation

enum Source: String, CaseIterable, Identifiable {
    case openMeteo = "Open-Meteo", amedas = "JMA AMeDAS", brightSky = "Bright Sky", wttr = "wttr.in"
    var id: String { rawValue }
}

enum Sky: String {
    case clear = "CLEAR", partly = "PARTLY CLOUDY", cloudy = "CLOUDY", fog = "FOG"
    case rain = "RAIN", snow = "SNOW", thunder = "THUNDER", unknown = "OBSERVATION"
    var symbol: String {
        switch self {
        case .clear: return "sun.max.fill"
        case .partly: return "cloud.sun.fill"
        case .cloudy: return "cloud.fill"
        case .fog: return "cloud.fog.fill"
        case .rain: return "cloud.rain.fill"
        case .snow: return "cloud.snow.fill"
        case .thunder: return "cloud.bolt.rain.fill"
        case .unknown: return "thermometer.medium"
        }
    }
}

struct Hour: Identifiable {
    let date: Date
    let temp: Double
    let sky: Sky
    var id: Date { date }
}

// Units: °C, km/h, mm, hPa. nil means the source doesn't report it.
struct Report {
    var temp: Double
    var sky: Sky = .unknown
    var feels, humidity, wind, rain, pressure, high, low, uv: Double?
    var sunrise, sunset: String?
    var note = ""
    var hours: [Hour] = []
}
