import SwiftUI

extension DynamicTypeSize {
    static func forZoom(_ scale: Double) -> DynamicTypeSize {
        if scale >= 1.5 { return .xxxLarge }
        if scale >= 1.25 { return .xxLarge }
        return scale > 1 ? .xLarge : .large
    }
}

private func temp(_ value: Double?) -> String {
    value.map { "\(Int($0.rounded()))°" } ?? "--"
}

private func percent(_ value: Double?) -> String {
    value.map { "\(Int($0.rounded()))%" } ?? "--"
}

struct DailyForecast: View {
    let days: [Day]
    let source: Source
    let select: (Day) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("\(days.count)-DAY FORECAST", systemImage: "calendar")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
            Text("From \(source.rawValue). Tap a day for details.")
                .font(.system(size: 10))
                .foregroundStyle(WeatherTheme.secondaryText)

            ForEach(days) { day in
                Button { select(day) } label: {
                    HStack(spacing: 8) {
                        Text(day.date.formatted(.dateTime.weekday(.abbreviated).locale(Locale(identifier: "en_US"))))
                            .frame(width: 38, alignment: .leading)
                        Image(systemName: day.sky.symbol(night: false))
                            .symbolRenderingMode(.multicolor)
                            .frame(width: 28)
                        Text(percent(day.chance))
                            .foregroundStyle(WeatherTheme.cyan)
                        Spacer()
                        Text(temp(day.low)).foregroundStyle(WeatherTheme.secondaryText)
                        Text(temp(day.high)).frame(width: 36, alignment: .trailing)
                        Image(systemName: "chevron.right").font(.system(size: 10))
                    }
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
            }
        }
        .padding(15)
        .background(WeatherTheme.panel.opacity(0.8), in: RoundedRectangle(cornerRadius: 15))
    }
}

struct DayDetail: View {
    let day: Day
    let hours: [Hour]
    @AppStorage("uiScale") private var scale = 1.0
    @Environment(\.dismiss) private var dismiss

    private var english: Locale { Locale(identifier: "en_US") }

    var body: some View {
        NavigationStack {
            List {
                Section(day.sky.rawValue) {
                    row("High / Low", "\(temp(day.high)) / \(temp(day.low))")
                    row("Chance of rain", percent(day.chance))
                    if let rain = day.rain { row("Total precipitation", String(format: "%.1f mm", rain)) }
                    if let wind = day.wind { row("Max wind", "\(Int(wind.rounded())) km/h") }
                    if let uv = day.uv { row("UV index", "\(Int(uv.rounded()))") }
                    if let sunrise = day.sunrise { row("Sunrise", sunrise) }
                    if let sunset = day.sunset { row("Sunset", sunset) }
                }
                if !hours.isEmpty {
                    Section("By the hour") {
                        ForEach(hours) { hour in
                            HStack {
                                Text(hour.date.formatted(date: .omitted, time: .shortened))
                                Spacer()
                                Image(systemName: hour.sky.symbol(night: hour.night))
                                    .symbolRenderingMode(.multicolor)
                                Text(percent(hour.chance))
                                    .foregroundStyle(WeatherTheme.cyan)
                                    .frame(minWidth: 48, alignment: .trailing)
                                Text(temp(hour.temp)).frame(minWidth: 40, alignment: .trailing)
                            }
                        }
                    }
                }
            }
            .navigationTitle(day.date.formatted(.dateTime.weekday(.wide).month().day().locale(english)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .dynamicTypeSize(DynamicTypeSize.forZoom(scale))
        .preferredColorScheme(.dark)
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value)
    }
}
