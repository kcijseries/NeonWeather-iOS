import SwiftUI

private func temp(_ value: Double?) -> String { WeatherUnits.temperature(value) }

private func percent(_ value: Double?) -> String {
    value.map { "\(Int($0.rounded()))%" } ?? "--"
}

struct DailyForecast: View {
    let days: [Day]
    let source: Source
    let select: (Day) -> Void
    @AppStorage("forecastDays") private var forecastLength = 10
    private var displayedDays: [Day] { Array(days.prefix(forecastLength)) }

    private func short(_ value: Double?) -> String {
        let text = temp(value)
        return text.hasSuffix("C") || text.hasSuffix("F") ? String(text.dropLast()) : text
    }

    // Shows where this day's low and high fall within the whole forecast.
    private func rangeBar(_ day: Day) -> some View {
        let bottom = displayedDays.compactMap(\.low).min() ?? 0
        let top = displayedDays.compactMap(\.high).max() ?? 1
        let span = max(top - bottom, 1)
        let start = ((day.low ?? bottom) - bottom) / span
        let end = ((day.high ?? bottom) - bottom) / span
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.15))
                Capsule()
                    .fill(LinearGradient(colors: [WeatherTheme.cyan, WeatherTheme.pink], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(proxy.size.width * (end - start), 4))
                    .offset(x: proxy.size.width * start)
            }
        }
        .frame(height: 4)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("\(displayedDays.count)-DAY FORECAST", systemImage: "calendar.day.timeline.left")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            Text("From \(source.rawValue). Tap a day for details.")
                .font(.system(size: 12.5))
                .foregroundStyle(WeatherTheme.secondaryText)

            ForEach(displayedDays) { day in
                Button { select(day) } label: {
                    HStack(spacing: 6) {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "en_US"))))
                            .frame(width: 40, alignment: .leading)
                        Image(systemName: day.sky.symbol(night: false))
                            .symbolRenderingMode(.multicolor)
                            .frame(width: 24)
                        Text(percent(day.chance))
                            .foregroundStyle(WeatherTheme.cyan)
                            .frame(width: 42, alignment: .trailing)
                        Text(short(day.low))
                            .foregroundStyle(WeatherTheme.secondaryText)
                            .frame(width: 34, alignment: .trailing)
                        rangeBar(day)
                        Text(short(day.high)).frame(width: 34, alignment: .trailing)
                        Image(systemName: "chevron.right").font(.system(size: 10))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.vertical, 6)
                    .contentShape(Rectangle())
                }
            }
        }
    }
}

struct DayDetail: View {
    let day: Day
    let hours: [Hour]
    @Environment(\.dismiss) private var dismiss

    private var english: Locale { Locale(identifier: "en_US") }

    var body: some View {
        NavigationStack {
            List {
                Section(day.sky.rawValue) {
                    row("High / Low", "\(temp(day.high)) / \(temp(day.low))")
                    row("Chance of rain", percent(day.chance))
                    if let rain = day.rain { row("Total precipitation", WeatherUnits.precipitation(rain)) }
                    if let wind = day.wind { row("Max wind", WeatherUnits.wind(wind)) }
                    if let uv = day.uv { row("UV index", "\(Int(uv.rounded()))") }
                    if let sunrise = day.sunrise { row("Sunrise", WeatherUnits.clockText(sunrise)) }
                    if let sunset = day.sunset { row("Sunset", WeatherUnits.clockText(sunset)) }
                }
                if !hours.isEmpty {
                    Section("By the hour") {
                        ForEach(hours) { hour in
                            HStack {
                                Text(WeatherUnits.clock(hour.date))
                                Spacer()
                                Image(systemName: hour.sky.symbol(night: hour.night))
                                    .symbolRenderingMode(.multicolor)
                                Text(percent(hour.chance))
                                    .foregroundStyle(WeatherTheme.cyan)
                                    .frame(minWidth: 48, alignment: .trailing)
                                Text(temp(hour.temp)).frame(minWidth: 52, alignment: .trailing)
                            }
                        }
                    }
                }
            }
            .navigationTitle(day.date.formatted(.dateTime.weekday(.wide).month().day().locale(english)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .preferredColorScheme(.dark)
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value)
    }
}
