import SwiftUI
import Charts

struct ForecastGraphs: View {
    let hours: [Hour]
    private var sample: [Hour] { Array(hours.filter { $0.date >= Date() }.prefix(24)) }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("FORECAST TRENDS", systemImage: "chart.xyaxis.line")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            if sample.isEmpty {
                Text("Hourly graph data is unavailable.").foregroundStyle(.secondary)
            } else {
                Text("Temperature")
                    .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                Chart(sample) { item in
                    AreaMark(x: .value("Time", item.date), y: .value("Temperature", displayedTemperature(item.temp)))
                        .foregroundStyle(WeatherTheme.cyan.opacity(0.12))
                    LineMark(x: .value("Time", item.date), y: .value("Temperature", displayedTemperature(item.temp)))
                        .foregroundStyle(WeatherTheme.cyan)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                    PointMark(x: .value("Time", item.date), y: .value("Temperature", displayedTemperature(item.temp)))
                        .foregroundStyle(WeatherTheme.pink)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                        AxisValueLabel(format: .dateTime.hour())
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
                .chartYAxisLabel(UserDefaults.standard.string(forKey: "temperatureUnit") == "F" ? "°F" : "°C")
                .frame(height: 150)
                Text("Precipitation probability")
                    .font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.8))
                Chart(sample) { item in
                    BarMark(x: .value("Time", item.date), y: .value("Chance", item.chance ?? 0))
                        .foregroundStyle(WeatherTheme.pink.gradient)
                }
                .chartYScale(domain: 0...100)
                .chartXAxis {
                    AxisMarks(values: .stride(by: .hour, count: 6)) { value in
                        AxisValueLabel(format: .dateTime.hour())
                            .foregroundStyle(.white.opacity(0.65))
                    }
                }
                .chartYAxisLabel("%")
                .frame(height: 115)
            }
        }
        .padding(16)
        .background(WeatherTheme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(WeatherTheme.purple.opacity(0.5)))
    }
    private func displayedTemperature(_ c: Double) -> Double {
        UserDefaults.standard.string(forKey: "temperatureUnit") == "F" ? c * 9 / 5 + 32 : c
    }
}


struct RainTimelineCard: View {
    let hours: [Hour]
    private var nextWetHour: Hour? {
        hours.first { $0.date > Date() && ($0.chance ?? 0) >= 40 }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("PRECIPITATION OUTLOOK", systemImage: "cloud.rain")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            if let nextWetHour {
                HStack(alignment: .firstTextBaseline) {
                    Text("Next likely around \(WeatherUnits.clock(nextWetHour.date))")
                        .font(.headline).foregroundStyle(.white)
                    Spacer()
                    Text("\(Int((nextWetHour.chance ?? 0).rounded()))%")
                        .font(.title3.weight(.bold)).foregroundStyle(WeatherTheme.pink)
                }
                Text("Forecast precipitation probability is at least 40%. This is a forecast, not a guarantee.")
                    .font(.caption).foregroundStyle(WeatherTheme.secondaryText)
            } else {
                Text("No hourly period currently reaches a 40% precipitation probability.")
                    .font(.subheadline).foregroundStyle(WeatherTheme.secondaryText)
            }
            HStack(spacing: 5) {
                ForEach(Array(hours.filter { $0.date >= Date() }.prefix(12))) { hour in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(WeatherTheme.cyan.opacity(0.18))
                            .frame(height: 34)
                            .overlay(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(WeatherTheme.pink.gradient)
                                    .frame(height: 34 * CGFloat(min(max(hour.chance ?? 0, 0), 100) / 100))
                            }
                        Text("\(Int((hour.chance ?? 0).rounded()))")
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(WeatherTheme.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            Text("Hourly precipitation probability (%)")
                .font(.caption2).foregroundStyle(WeatherTheme.secondaryText)
        }
        .padding(15)
        .background(WeatherTheme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(WeatherTheme.pink.opacity(0.3)))
    }
}

struct ProviderComparison: View {
    let results: [Source: Result<Report, Error>]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("PROVIDER COMPARISON", systemImage: "arrow.left.arrow.right")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            ForEach(Source.allCases) { source in
                if case .success(let report)? = results[source] {
                    HStack {
                        Text(source.rawValue).font(.subheadline)
                        Spacer()
                        Text(WeatherUnits.temperature(report.temp))
                            .font(.system(.title3, design: .rounded).weight(.semibold))
                        Text(report.sky.rawValue).font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(WeatherTheme.secondaryText).frame(width: 92, alignment: .trailing)
                    }
                    .foregroundStyle(.white)
                    Divider().overlay(WeatherTheme.purple.opacity(0.35))
                }
            }
            let temps = Source.allCases.compactMap { source -> Double? in
                guard case .success(let report)? = results[source] else { return nil }
                return report.temp
            }
            if let low = temps.min(), let high = temps.max() {
                let difference = high - low
                let shown = UserDefaults.standard.string(forKey: "temperatureUnit") == "F" ? difference * 9 / 5 : difference
                Text(String(format: "Provider spread: %.1f°%@", shown, UserDefaults.standard.string(forKey: "temperatureUnit") == "F" ? "F" : "C"))
                    .font(.caption).foregroundStyle(WeatherTheme.pink)
            }
            Text("Sources are shown independently; values are not averaged. AMeDAS is an observation source and may not provide forecasts.")
                .font(.caption2).foregroundStyle(WeatherTheme.secondaryText)
        }
        .padding(16)
        .background(WeatherTheme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(WeatherTheme.cyan.opacity(0.25)))
    }
}

struct AirQualityCard: View {
    let report: AirQualityReport?
    let error: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("AIR QUALITY", systemImage: "aqi.medium")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            if let value = report?.current.us_aqi ?? report?.current.european_aqi {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(Int(value.rounded()))")
                        .font(.system(size: 38, weight: .light, design: .rounded))
                        .foregroundStyle(.white)
                    VStack(alignment: .leading) {
                        Text(AQICategory.label(value)).foregroundStyle(WeatherTheme.pink).font(.headline)
                        Text(report?.current.us_aqi != nil ? "US AQI" : "European AQI")
                            .font(.caption).foregroundStyle(WeatherTheme.secondaryText)
                    }
                }
                HStack {
                    airMetric("PM2.5", report?.current.pm2_5, "µg/m³")
                    airMetric("PM10", report?.current.pm10, "µg/m³")
                    airMetric("Ozone", report?.current.ozone, "µg/m³")
                }
            } else {
                Text(error ?? "Air quality data unavailable.")
                    .font(.subheadline).foregroundStyle(WeatherTheme.secondaryText)
            }
            Text("Source: Open-Meteo Air Quality API. AQI is provider-reported.")
                .font(.caption2).foregroundStyle(WeatherTheme.secondaryText)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(WeatherTheme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(WeatherTheme.purple.opacity(0.45)))
    }
    private func airMetric(_ title: String, _ value: Double?, _ unit: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(WeatherTheme.secondaryText)
            Text(value.map { String(format: "%.1f %@", $0, unit) } ?? "--")
                .font(.caption.weight(.semibold)).foregroundStyle(.white)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SunMoonCard: View {
    let sunrise: String?
    let sunset: String?
    private var phase: (String, String) {
        let age = moonAge(Date())
        let fraction = age / 29.530588853
        let waxing = fraction < 0.5
        let illuminated = (1 - cos(2 * Double.pi * fraction)) / 2
        let name: String
        switch fraction {
        case ..<0.04, 0.96...: name = "New moon"
        case 0.21..<0.29: name = "First quarter"
        case 0.46..<0.54: name = "Full moon"
        case 0.71..<0.79: name = "Last quarter"
        default: name = waxing ? "Waxing" : "Waning"
        }
        return (name, "\(Int((illuminated * 100).rounded()))% illuminated")
    }
    var body: some View {
        HStack(spacing: 18) {
            Image(systemName: "moonphase.waning.crescent")
                .font(.system(size: 34)).foregroundStyle(WeatherTheme.pink)
            VStack(alignment: .leading, spacing: 4) {
                Text("SUN & MOON").font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(WeatherTheme.cyan)
                Text("Sunrise \(WeatherUnits.clockText(sunrise))  ·  Sunset \(WeatherUnits.clockText(sunset))")
                    .font(.subheadline).foregroundStyle(.white)
                Text("\(phase.0) · \(phase.1)").font(.caption).foregroundStyle(WeatherTheme.secondaryText)
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .background(WeatherTheme.panel.opacity(0.85), in: RoundedRectangle(cornerRadius: 16))
    }
    private func moonAge(_ date: Date) -> Double {
        let knownNewMoon = Date(timeIntervalSince1970: 947182440)
        let days = date.timeIntervalSince(knownNewMoon) / 86400
        return days.truncatingRemainder(dividingBy: 29.530588853)
    }
}
