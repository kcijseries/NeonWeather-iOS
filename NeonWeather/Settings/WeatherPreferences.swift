import Foundation
import CoreLocation

struct SavedLocation: Codable, Identifiable, Equatable {
    var id: String { "\(name)|\(latitude)|\(longitude)" }
    let name: String
    let latitude: Double
    let longitude: Double
}

enum WeatherUnits {
    static func temperature(_ celsius: Double?) -> String {
        guard let celsius else { return "--" }
        let fahrenheit = UserDefaults.standard.string(forKey: "temperatureUnit") == "F"
        let value = fahrenheit ? celsius * 9 / 5 + 32 : celsius
        return "\(Int(value.rounded()))°\(fahrenheit ? "F" : "C")"
    }
    static func wind(_ kmh: Double?) -> String {
        guard let kmh else { return "--" }
        let unit = UserDefaults.standard.string(forKey: "windUnit") ?? "km/h"
        let value: Double
        switch unit {
        case "m/s": value = kmh / 3.6
        case "mph": value = kmh / 1.609344
        default: value = kmh
        }
        return String(format: "%.1f %@", value, unit)
    }
    static func precipitation(_ mm: Double?) -> String {
        guard let mm else { return "--" }
        let inches = UserDefaults.standard.string(forKey: "precipUnit") == "in"
        return String(format: "%.1f %@", inches ? mm / 25.4 : mm, inches ? "in" : "mm")
    }
    static func visibility(_ km: Double?) -> String {
        guard let km else { return "--" }
        let miles = UserDefaults.standard.string(forKey: "visibilityUnit") == "mi"
        return String(format: "%.1f %@", miles ? km / 1.609344 : km, miles ? "mi" : "km")
    }
    static func pressure(_ hpa: Double?) -> String {
        guard let hpa else { return "--" }
        let unit = UserDefaults.standard.string(forKey: "pressureUnit") ?? "hPa"
        let value: Double
        switch unit {
        case "inHg": value = hpa * 0.029529983
        case "mmHg": value = hpa * 0.750061683
        default: value = hpa
        }
        return String(format: "%.1f %@", value, unit)
    }
    static func clock(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = UserDefaults.standard.string(forKey: "timeFormat") == "12h" ? "h:mm a" : "HH:mm"
        return formatter.string(from: date)
    }
    static func clockText(_ value: String?) -> String {
        guard let value else { return "--" }
        let input = DateFormatter()
        input.locale = Locale(identifier: "en_US_POSIX")
        for pattern in ["h:mm a", "hh:mm a", "H:mm", "HH:mm"] {
            input.dateFormat = pattern
            if let date = input.date(from: value) {
                let output = DateFormatter()
                output.locale = Locale(identifier: "en_US_POSIX")
                output.dateFormat = UserDefaults.standard.string(forKey: "timeFormat") == "12h" ? "h:mm a" : "HH:mm"
                return output.string(from: date)
            }
        }
        return value
    }
}

enum AQICategory {
    static func label(_ value: Double) -> String {
        switch value {
        case ...50: return "Good"
        case ...100: return "Moderate"
        case ...150: return "Unhealthy for sensitive groups"
        case ...200: return "Unhealthy"
        case ...300: return "Very unhealthy"
        default: return "Hazardous"
        }
    }
}
