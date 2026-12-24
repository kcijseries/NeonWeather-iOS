import SwiftUI

struct ContentView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    @StateObject private var store = WeatherStore()
    @StateObject private var locator = LocationProvider()
    @AppStorage("source") private var choice: Source = .openMeteo
    @AppStorage("uiScale") private var scale = 1.0
    @State private var showSettings = false
    @State private var selectedDay: Day?

    // AMeDAS has no forecast, so fall back to a source that does.
    private var daily: (source: Source, report: Report)? {
        if let shown, !shown.report.days.isEmpty { return shown }
        for source in [Source.openMeteo, .wttr, .brightSky] {
            if case .success(let report)? = store.results[source], !report.days.isEmpty { return (source, report) }
        }
        return nil
    }

    // Falls back to another forecast source if the chosen one fails.
    private var shown: (source: Source, report: Report)? {
        for source in [choice, .openMeteo, .wttr, .brightSky] {
            if case .success(let report)? = store.results[source] { return (source, report) }
        }
        return nil
    }

    var body: some View {
        ZStack {
            NeonBackground()

            ScrollView(showsIndicators: false) {
                ZoomLayout(scale: scale) {
                VStack(spacing: 20) {
                    header
                    if let problem = locator.problem {
                        Text(problem).foregroundStyle(WeatherTheme.pink)
                    }
                    if let shown {
                        currentConditions(shown.source, shown.report)
                        if !shown.report.hours.isEmpty { hourlyForecast(shown.report) }
                        if let daily {
                            DailyForecast(days: daily.report.days, source: daily.source) { selectedDay = $0 }
                        }
                        metricGrid(shown.report)
                    } else if locator.problem == nil {
                        if store.loading || locator.location == nil {
                            ProgressView().tint(WeatherTheme.cyan)
                        } else {
                            Text("No source responded. Tap refresh.").foregroundStyle(.white)
                        }
                    }
                    credits
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 35)
                .scaleEffect(scale, anchor: .topLeading)
                }
            }
            .clipped()
            .refreshable { locator.request() }
        }
        .sheet(isPresented: $showSettings) { SettingsView(results: store.results) }
        .sheet(item: $selectedDay) { day in
            DayDetail(day: day, hours: daily?.report.hours.filter {
                Calendar.current.isDate($0.date, inSameDayAs: day.date)
            } ?? [])
        }
        .onAppear { locator.request() }
        .onChange(of: locator.location) { _, location in
            guard let location else { return }
            Task { await store.load(location) }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { showSettings = true } label: {
                Image("NeonWeatherLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 58, height: 58)
            }
            .accessibilityLabel("Settings")

            Text("NeonWeather")
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            Button { locator.request() } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.title2)
                    .foregroundStyle(WeatherTheme.cyan)
            }
        }
        .padding(.vertical, 7)
    }

    private func degrees(_ value: Double?) -> String {
        value.map { "\(Int($0.rounded()))°" } ?? "--"
    }

    private func currentConditions(_ source: Source, _ r: Report) -> some View {
        VStack(spacing: 6) {
            Text(store.place)
            Image(systemName: r.sky.symbol(night: r.night))
                .symbolRenderingMode(.multicolor)
                .font(.system(size: 37))
            Text(r.sky.rawValue)
            Text(degrees(r.temp))
                .font(.system(size: 100, weight: .ultraLight, design: .rounded))
            Text("FEELS LIKE \(degrees(r.feels))")
            Text("HIGH \(degrees(r.high))  /  LOW \(degrees(r.low))")
            Text("SOURCE: \(source.rawValue)")
                .foregroundStyle(WeatherTheme.cyan)
            if !r.note.isEmpty { Text(r.note) }
        }
        .font(.system(size: 12, weight: .medium, design: .monospaced))
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var credits: some View {
        Text("Data: Open-Meteo.com (CC BY 4.0) · Japan Meteorological Agency (edited) · DWD via Bright Sky · wttr.in")
            .font(.caption2)
            .foregroundStyle(WeatherTheme.secondaryText)
    }

    private func hourlyForecast(_ r: Report) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("FORECAST", systemImage: "clock")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(r.hours.filter { $0.date > Date().addingTimeInterval(-3600) }.prefix(12)) { hour in
                        forecastItem(
                            hour.date.formatted(date: .omitted, time: .shortened),
                            degrees(hour.temp),
                            hour.sky.symbol(night: hour.night),
                            hour.chance
                        )
                    }
                }
            }
        }
        .padding(15)
        .background(
            WeatherTheme.panel.opacity(0.8),
            in: RoundedRectangle(cornerRadius: 15)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(WeatherTheme.cyan.opacity(0.3), lineWidth: 1)
        }
        .shadow(color: WeatherTheme.purple.opacity(0.2), radius: 12)
    }

    private func forecastItem(
        _ time: String,
        _ temperature: String,
        _ symbol: String,
        _ chance: Double?
    ) -> some View {
        VStack(spacing: 9) {
            Text(time)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.secondaryText)

            Image(systemName: symbol)
                .font(.system(size: 19))
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(.white)
                .frame(height: 24)

            Text(temperature)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(chance.map { "\(Int($0.rounded()))%" } ?? "--")
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)
        }
    }

    private func number(_ value: Double?, _ unit: String) -> String {
        value.map { "\(Int($0.rounded()))\(unit)" } ?? "--"
    }

    private func metricGrid(_ r: Report) -> some View {
        LazyVGrid(columns: columns, spacing: 4) {
            NeonWeatherCard(title: "Precipitation", value: r.rain.map { String(format: "%.1f mm", $0) } ?? "--",
                            detail: "RECENT", symbol: "cloud.drizzle")
            NeonWeatherCard(title: "Wind", value: number(r.wind, " km/h"), detail: "SPEED",
                            symbol: "wind", accent: WeatherTheme.pink)
            NeonWeatherCard(title: "Sunrise", value: r.sunrise ?? "--", detail: "SUNSET \(r.sunset ?? "--")",
                            symbol: "sunrise", accent: WeatherTheme.pink)
            NeonWeatherCard(title: "UV Index", value: number(r.uv, ""), detail: "DAILY", symbol: "sun.max")
            NeonWeatherCard(title: "Humidity", value: number(r.humidity, "%"), detail: "RELATIVE", symbol: "humidity")
            NeonWeatherCard(title: "Pressure", value: number(r.pressure, ""), detail: "hPa",
                            symbol: "gauge", accent: WeatherTheme.pink)
        }
    }
}

#Preview {
    ContentView()
}
