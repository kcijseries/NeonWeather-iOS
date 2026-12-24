import CoreLocation

struct NoData: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

enum WeatherService {
    static func fetch(_ source: Source, at c: CLLocationCoordinate2D) async throws -> Report {
        switch source {
        case .openMeteo: return try await openMeteo(c)
        case .amedas: return try await amedas(c)
        case .brightSky: return try await brightSky(c)
        case .wttr: return try await wttr(c)
        }
    }

    private static func data(_ url: String) async throws -> Data {
        guard let u = URL(string: url) else { throw NoData("Bad URL") }
        var request = URLRequest(url: u, timeoutInterval: 20)
        request.setValue("NeonWeather/1.0", forHTTPHeaderField: "User-Agent")
        let (body, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 404 { throw NoData("No data for this location") }
        guard status == 200 else { throw NoData("Server error \(status)") }
        return body
    }

    private static func json<T: Decodable>(_ type: T.Type, _ url: String) async throws -> T {
        try JSONDecoder().decode(T.self, from: try await data(url))
    }

    // MARK: Open-Meteo
    private struct OM: Decodable {
        struct Current: Decodable {
            let temperature_2m, apparent_temperature, relative_humidity_2m, precipitation, wind_speed_10m, pressure_msl, visibility: Double
            let weather_code, is_day: Int
        }
        struct Hourly: Decodable { let time: [Double]; let temperature_2m: [Double?]; let weather_code, is_day: [Int?]; let precipitation_probability: [Double?] }
        struct Daily: Decodable { let time: [Double]
            let temperature_2m_max, temperature_2m_min, uv_index_max, sunrise, sunset: [Double?]
            let weather_code, precipitation_probability_max, precipitation_sum, wind_speed_10m_max: [Double?]
        }
        let current: Current; let hourly: Hourly; let daily: Daily
    }

    private static func wmo(_ code: Int) -> Sky {
        switch code {
        case 0: return .clear
        case 1, 2: return .partly
        case 3: return .cloudy
        case 45, 48: return .fog
        case 51...67, 80...82: return .rain
        case 71...77, 85, 86: return .snow
        case 95...99: return .thunder
        default: return .unknown
        }
    }

    private static func openMeteo(_ c: CLLocationCoordinate2D) async throws -> Report {
        let fields = "temperature_2m,apparent_temperature,relative_humidity_2m,precipitation,weather_code,is_day,wind_speed_10m,pressure_msl,visibility"
        let url = "https://api.open-meteo.com/v1/forecast?latitude=\(c.latitude)&longitude=\(c.longitude)&current=\(fields)&hourly=temperature_2m,weather_code,is_day,precipitation_probability&daily=temperature_2m_max,temperature_2m_min,uv_index_max,sunrise,sunset,weather_code,precipitation_probability_max,precipitation_sum,wind_speed_10m_max&timezone=auto&timeformat=unixtime&forecast_days=10"
        let r = try await json(OM.self, url)
        let now = r.current
        var report = Report(temp: now.temperature_2m, sky: wmo(now.weather_code))
        report.night = now.is_day == 0
        report.feels = now.apparent_temperature
        report.humidity = now.relative_humidity_2m
        report.wind = now.wind_speed_10m
        report.rain = now.precipitation
        report.pressure = now.pressure_msl
        report.visibility = now.visibility / 1000
        report.high = r.daily.temperature_2m_max.first ?? nil
        report.low = r.daily.temperature_2m_min.first ?? nil
        report.uv = r.daily.uv_index_max.first ?? nil
        report.sunrise = clock(r.daily.sunrise.first ?? nil)
        report.sunset = clock(r.daily.sunset.first ?? nil)
        for i in r.hourly.time.indices {
            guard let t = r.hourly.temperature_2m[i], let code = r.hourly.weather_code[i] else { continue }
            report.hours.append(Hour(date: Date(timeIntervalSince1970: r.hourly.time[i]), temp: t, sky: wmo(code), night: r.hourly.is_day[i] == 0,
                                     chance: r.hourly.precipitation_probability[i]))
        }
        let d = r.daily
        for i in d.time.indices {
            var day = Day(date: Date(timeIntervalSince1970: d.time[i] + 43200))
            day.sky = d.weather_code[i].map { wmo(Int($0)) } ?? .unknown
            day.high = d.temperature_2m_max[i]
            day.low = d.temperature_2m_min[i]
            day.chance = d.precipitation_probability_max[i]
            day.rain = d.precipitation_sum[i]
            day.wind = d.wind_speed_10m_max[i]
            day.uv = d.uv_index_max[i]
            day.sunrise = clock(d.sunrise[i])
            day.sunset = clock(d.sunset[i])
            report.days.append(day)
        }
        return report
    }

    private static func clock(_ unix: Double?) -> String? {
        unix.map { Date(timeIntervalSince1970: $0).formatted(date: .omitted, time: .shortened) }
    }

    // MARK: JMA AMeDAS (observations only)
    private struct Station: Decodable { let lat, lon: [Double]; let enName: String }

    private static func amedas(_ c: CLLocationCoordinate2D) async throws -> Report {
        let base = "https://www.jma.go.jp/bosai/amedas"
        let latest = String(decoding: try await data("\(base)/data/latest_time.txt"), as: UTF8.self)
        let stamp = String(latest.prefix(19).filter(\.isNumber))
        let table = try await json([String: Station].self, "\(base)/const/amedastable.json")
        let raw = try JSONSerialization.jsonObject(with: try await data("\(base)/data/map/\(stamp).json"))
        guard let map = raw as? [String: [String: Any]] else { throw NoData("Unexpected JMA data") }

        func value(_ code: String, _ key: String) -> Double? {
            guard let pair = map[code]?[key] as? [Any], pair.count > 1,
                  (pair[1] as? NSNumber)?.intValue == 0 else { return nil }
            return (pair[0] as? NSNumber)?.doubleValue
        }
        let here = CLLocation(latitude: c.latitude, longitude: c.longitude)
        func distance(_ s: Station) -> Double {
            here.distance(from: CLLocation(latitude: s.lat[0] + s.lat[1] / 60, longitude: s.lon[0] + s.lon[1] / 60))
        }
        let nearest = table.filter { value($0.key, "temp") != nil }
            .map { (code: $0.key, name: $0.value.enName, meters: distance($0.value)) }
            .min { $0.meters < $1.meters }
        guard let s = nearest, s.meters < 60_000, let temp = value(s.code, "temp") else {
            throw NoData("Japan only: no station within 60 km")
        }
        var report = Report(temp: temp)
        report.humidity = value(s.code, "humidity")
        report.wind = value(s.code, "wind").map { $0 * 3.6 }
        report.rain = value(s.code, "precipitation1h")
        report.pressure = value(s.code, "normalPressure")
        report.note = "Observed at \(s.name), \(Int(s.meters / 1000)) km away. No forecast."
        return report
    }

    // MARK: Bright Sky (DWD)
    private struct BS: Decodable {
        struct Row: Decodable {
            let timestamp: String
            let temperature, relative_humidity, wind_speed, precipitation, pressure_msl, precipitation_probability, visibility: Double?
            let icon: String?
        }
        let weather: [Row]
    }

    private static func brightIcon(_ icon: String?) -> Sky {
        let name = icon ?? ""
        if name.hasPrefix("clear") { return .clear }
        if name.hasPrefix("partly") { return .partly }
        switch name {
        case "cloudy", "wind": return .cloudy
        case "fog": return .fog
        case "rain", "hail": return .rain
        case "snow", "sleet": return .snow
        case "thunderstorm": return .thunder
        default: return .unknown
        }
    }

    private static func brightSky(_ c: CLLocationCoordinate2D) async throws -> Report {
        let iso = ISO8601DateFormatter()
        let start = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970 / 3600) * 3600)
        let url = "https://api.brightsky.dev/weather?lat=\(c.latitude)&lon=\(c.longitude)&date=\(iso.string(from: start))&last_date=\(iso.string(from: Calendar.current.startOfDay(for: start).addingTimeInterval(7 * 86400 - 3600)))"
        let rows = try await json(BS.self, url).weather
        guard let now = rows.first, let temp = now.temperature else { throw NoData("No data for this location") }
        var report = Report(temp: temp, sky: brightIcon(now.icon))
        report.night = now.icon?.hasSuffix("night") == true
        report.humidity = now.relative_humidity
        report.wind = now.wind_speed
        report.rain = now.precipitation
        report.pressure = now.pressure_msl
        report.visibility = now.visibility.map { $0 / 1000 }
        report.note = "Today covers the remaining hours only."
        report.hours = rows.compactMap { row in
            guard let date = iso.date(from: row.timestamp), let t = row.temperature else { return nil }
            return Hour(date: date, temp: t, sky: brightIcon(row.icon), night: row.icon?.hasSuffix("night") == true,
                        chance: row.precipitation_probability)
        }
        let grouped = Dictionary(grouping: report.hours) { Calendar.current.startOfDay(for: $0.date) }
        report.days = grouped.keys.sorted().prefix(7).map { date in
            let hours = (grouped[date] ?? []).sorted { $0.date < $1.date }
            var day = Day(date: date.addingTimeInterval(43200))
            day.sky = hours[hours.count / 2].sky
            day.high = hours.map(\.temp).max()
            day.low = hours.map(\.temp).min()
            day.chance = hours.compactMap(\.chance).max()
            return day
        }
        report.high = report.days.first?.high
        report.low = report.days.first?.low
        return report
    }

    // MARK: wttr.in
    private struct WT: Decodable {
        struct Now: Decodable { let temp_C, FeelsLikeC, humidity, precipMM, pressure, windspeedKmph, weatherCode: String
            let visibility: String? }
        struct Slot: Decodable { let time, tempC, weatherCode, chanceofrain: String }
        struct Astro: Decodable { let sunrise, sunset: String }
        struct Day: Decodable { let date, maxtempC, mintempC, uvIndex: String; let astronomy: [Astro]; let hourly: [Slot] }
        let current_condition: [Now]; let weather: [Day]
    }

    private static func wwo(_ text: String) -> Sky {
        switch Int(text) ?? 0 {
        case 113: return .clear
        case 116: return .partly
        case 119, 122: return .cloudy
        case 143, 248, 260: return .fog
        case 200, 386...395: return .thunder
        case 179, 227, 230, 323...338, 368, 371: return .snow
        case 176...385: return .rain
        default: return .unknown
        }
    }

    private static func wttr(_ c: CLLocationCoordinate2D) async throws -> Report {
        let r = try await json(WT.self, "https://wttr.in/\(c.latitude),\(c.longitude)?format=j1")
        guard let now = r.current_condition.first, let temp = Double(now.temp_C) else { throw NoData("No data") }
        var report = Report(temp: temp, sky: wwo(now.weatherCode))
        let clockHour = Calendar.current.component(.hour, from: Date())
        report.night = clockHour < 6 || clockHour >= 18
        report.feels = Double(now.FeelsLikeC)
        report.humidity = Double(now.humidity)
        report.wind = Double(now.windspeedKmph)
        report.rain = Double(now.precipMM)
        report.pressure = Double(now.pressure)
        report.visibility = now.visibility.flatMap(Double.init)
        if let today = r.weather.first {
            report.high = Double(today.maxtempC)
            report.low = Double(today.mintempC)
            report.uv = Double(today.uvIndex)
            report.sunrise = today.astronomy.first?.sunrise
            report.sunset = today.astronomy.first?.sunset
        }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        for day in r.weather {
            guard let midnight = parser.date(from: day.date) else { continue }
            for slot in day.hourly {
                guard let t = Double(slot.tempC), let hhmm = Double(slot.time) else { continue }
                report.hours.append(Hour(date: midnight.addingTimeInterval(hhmm * 36), temp: t, sky: wwo(slot.weatherCode), night: hhmm < 600 || hhmm >= 1800,
                                         chance: Double(slot.chanceofrain)))
            }
            var summary = Day(date: midnight.addingTimeInterval(43200))
            summary.sky = day.hourly.count > 4 ? wwo(day.hourly[4].weatherCode) : .unknown
            summary.high = Double(day.maxtempC)
            summary.low = Double(day.mintempC)
            summary.uv = Double(day.uvIndex)
            summary.chance = day.hourly.compactMap { Double($0.chanceofrain) }.max()
            summary.sunrise = day.astronomy.first?.sunrise
            summary.sunset = day.astronomy.first?.sunset
            report.days.append(summary)
        }
        return report
    }
}
