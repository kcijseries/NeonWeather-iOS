import Foundation

enum Source: String, CaseIterable, Identifiable, Codable {
    case openMeteo = "Open-Meteo", amedas = "JMA AMeDAS", brightSky = "Bright Sky", wttr = "wttr.in"
    var id: String { rawValue }
}

enum Sky: String, Codable {
    case clear = "CLEAR", partly = "PARTLY CLOUDY", cloudy = "CLOUDY", fog = "FOG"
    case rain = "RAIN", snow = "SNOW", thunder = "THUNDER", unknown = "OBSERVATION"
    func symbol(night: Bool) -> String {
        if night && self == .clear { return "moon.stars.fill" }
        if night && self == .partly { return "cloud.moon.fill" }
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

struct Hour: Identifiable, Codable {
    let date: Date
    let temp: Double
    let sky: Sky
    var night = false
    var chance: Double? = nil
    var id: Date { date }
}

struct Day: Identifiable, Codable {
    let date: Date
    var sky: Sky = .unknown
    var high, low, chance, rain, wind, uv: Double?
    var sunrise, sunset: String?
    var id: Date { date }
}

// Units: °C, km/h, mm, hPa. nil means the source doesn't report it.
struct Report: Codable {
    var temp: Double
    var sky: Sky = .unknown
    var night = false
    var feels, humidity, wind, rain, pressure, high, low, uv, visibility: Double?
    var sunrise, sunset: String?
    var note = ""
    var hours: [Hour] = []
    var days: [Day] = []
}
