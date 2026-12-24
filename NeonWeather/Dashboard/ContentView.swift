import SwiftUI

struct ContentView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    @StateObject private var store = WeatherStore()
    @StateObject private var locator = LocationProvider()
    @State private var choice: Source = .openMeteo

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
                VStack(spacing: 20) {
                    header
                    if let problem = locator.problem {
                        Text(problem).foregroundStyle(WeatherTheme.pink)
                    }
                    if let shown {
                        currentConditions(shown.source, shown.report)
                        if !shown.report.hours.isEmpty { hourlyForecast(shown.report) }
                        metricGrid(shown.report)
                    } else if locator.problem == nil {
                        if store.loading || locator.location == nil {
                            ProgressView().tint(WeatherTheme.cyan)
                        } else {
                            Text("No source responded. Tap refresh.").foregroundStyle(.white)
                        }
                    }
                    sourceList
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 35)
            }
            .refreshable { locator.request() }
        }
        .onAppear { locator.request() }
        .onChange(of: locator.location) { _, location in
            guard let location else { return }
            Task { await store.load(location) }
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("NeonWeatherLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)

            Text("NeonWeather")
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
            Image(systemName: r.sky.symbol)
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

    private var sourceList: some View {
        VStack(spacing: 8) {
            ForEach(Source.allCases) { source in
                Button { choice = source } label: {
                    HStack {
                        Image(systemName: choice == source ? "hexagon.fill" : "hexagon")
                        Text(source.rawValue)
                        Spacer()
                        status(store.results[source])
                    }
                    .padding(12)
                    .background(WeatherTheme.panel, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            Text("Data: Open-Meteo.com (CC BY 4.0) · Japan Meteorological Agency (edited) · DWD via Bright Sky · wttr.in")
                .font(.caption2)
                .foregroundStyle(WeatherTheme.secondaryText)
        }
        .font(.system(size: 12, design: .monospaced))
        .foregroundStyle(.white)
    }

    @ViewBuilder
    private func status(_ result: Result<Report, Error>?) -> some View {
        switch result {
        case .success(let r)?: Text(degrees(r.temp))
        case .failure(let error)?:
            Text(error.localizedDescription).font(.caption2).foregroundStyle(WeatherTheme.pink)
        case nil: Text("…")
        }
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
                            hour.sky.symbol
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
        _ symbol: String
    ) -> some View {
        VStack(spacing: 9) {
            Text(time)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.secondaryText)

            Image(systemName: symbol)
                .font(.system(size: 19))
                .foregroundStyle(.yellow)

            Text(temperature)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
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
