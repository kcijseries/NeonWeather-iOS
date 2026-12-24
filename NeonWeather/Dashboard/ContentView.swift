import SwiftUI
import CoreLocation
import UniformTypeIdentifiers

struct ContentView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    @StateObject private var store = WeatherStore()
    @StateObject private var locator = LocationProvider()
    @AppStorage("source") private var choice: Source = .openMeteo
    @AppStorage("uiScale") private var scale = 1.25
    @AppStorage("timeFormat") private var timeFormat = "24h"
    @AppStorage("locationMode") private var locationMode = "gps"
    @AppStorage("autoRefreshMinutes") private var autoRefreshMinutes = 30
    @AppStorage("savedLocationsJSON") private var savedLocationsJSON = "[]"
    @Environment(\.scenePhase) private var scenePhase
    @State private var activeSavedLocation: SavedLocation?
    @State private var showSettings = false
    @State private var selectedDay: Day?
    @State private var airQuality: AirQualityReport?
    @State private var airQualityError: String?
    @AppStorage("showAQI") private var showAQI = true
    @AppStorage("showSunMoon") private var showSunMoon = true
    @AppStorage("showProviderComparison") private var showProviderComparison = true
    @AppStorage("showForecastGraphs") private var showForecastGraphs = true
    @AppStorage("showRadar") private var showRadar = true
    @AppStorage("showPrecipitationCard") private var showPrecipitationCard = true
    @AppStorage("showWindCard") private var showWindCard = true
    @AppStorage("showSunriseCard") private var showSunriseCard = true
    @AppStorage("showUVCard") private var showUVCard = true
    @AppStorage("showHumidityCard") private var showHumidityCard = true
    @AppStorage("showPressureCard") private var showPressureCard = true
    @AppStorage("showVisibilityCard") private var showVisibilityCard = true
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("reduceAnimations") private var reduceAnimations = false
    @State private var hapticTrigger = 0
    @State private var draggingSection: String?
    @AppStorage("metricOrderJSON") private var metricOrderJSON = "[\"precipitation\",\"wind\",\"sunrise\",\"uv\",\"humidity\",\"pressure\",\"visibility\"]"
    @AppStorage("dashboardOrderJSON") private var dashboardOrderJSON = "[\"metricGrid\",\"rainTimeline\",\"forecastGraphs\",\"providerComparison\",\"radar\",\"airQuality\",\"sunMoon\",\"dailyForecast\"]"

    // AMeDAS has no forecast, so fall back to a source that does.
    private var daily: (source: Source, report: Report)? {
        if let shown, !shown.report.days.isEmpty { return shown }
        for source in [Source.openMeteo, .wttr, .brightSky] {
            if case .success(let report)? = store.results[source], !report.days.isEmpty { return (source, report) }
        }
        return nil
    }

    // Falls back to another forecast source if the chosen one fails.
    private var persistedSavedLocation: SavedLocation? {
        guard let data = savedLocationsJSON.data(using: .utf8),
              let locations = try? JSONDecoder().decode([SavedLocation].self, from: data) else { return nil }
        return locations.first { $0.id == locationMode }
    }

    private var shown: (source: Source, report: Report)? {
        for source in [choice, .openMeteo, .wttr, .brightSky] {
            if case .success(let report)? = store.results[source] { return (source, report) }
        }
        return nil
    }

    private var activeCoordinate: CLLocationCoordinate2D? {
        if let saved = activeSavedLocation ?? persistedSavedLocation, locationMode != "gps" {
            return CLLocationCoordinate2D(latitude: saved.latitude, longitude: saved.longitude)
        }
        return locator.location?.coordinate
    }
    private var activeCoordinateKey: String {
        guard let c = activeCoordinate else { return "none" }
        return "\(c.latitude),\(c.longitude)"
    }

    var body: some View {
        ZStack {
            GeometryReader { proxy in
                Image("NeonWeatherBackground")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }
            .ignoresSafeArea()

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
                        ForEach(dashboardOrder, id: \.self) { key in
                            dashboardSection(key, source: shown.source, report: shown.report)
                                .accessibilityHint("Touch and hold to move this section")
                                .onDrag {
                                    draggingSection = key
                                    return NSItemProvider(object: key as NSString)
                                }
                                .onDrop(of: [UTType.text], delegate: DashboardReorderDelegate(
                                    item: key,
                                    order: Binding(
                                        get: { dashboardOrder },
                                        set: { saveDashboardOrder($0) }
                                    ),
                                    dragging: $draggingSection
                                ))
                        }
                    } else if locator.problem == nil {
                        if store.loading || locator.location == nil {
                            ProgressView().tint(WeatherTheme.cyan)
                        } else {
                            Text("No source responded. Tap refresh.").foregroundStyle(.white)
                        }
                    }
                        }
                .padding(.horizontal, 12)
                .padding(.bottom, 35)
                .scaleEffect(scale, anchor: .topLeading)
                }
            }
            .clipped()
            .refreshable { refreshWeather() }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(results: store.results) { saved in
                activeSavedLocation = saved
                if let saved {
                    let coordinate = CLLocationCoordinate2D(latitude: saved.latitude, longitude: saved.longitude)
                    Task { await store.load(CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude), placeName: saved.name) }
                } else {
                    locator.request()
                }
            }
        }
        .sheet(item: $selectedDay) { day in
            DayDetail(day: day, hours: daily?.report.hours.filter {
                Calendar.current.isDate($0.date, inSameDayAs: day.date)
            } ?? [])
        }
        .onAppear {
            if !UserDefaults.standard.bool(forKey: "didApply125PercentDefault") {
                UserDefaults.standard.set(1.25, forKey: "uiScale")
                UserDefaults.standard.set(true, forKey: "didApply125PercentDefault")
            }
            if scale > 1.25 { scale = 1.25 }
            refreshIfStale(forceInitial: false)
        }
        .task(id: activeCoordinateKey) {
            guard let coordinate = activeCoordinate else { return }
            do {
                airQuality = try await AirQualityService.fetch(at: coordinate)
                airQualityError = nil
            } catch {
                airQualityError = error.localizedDescription
            }
        }
        .task(id: store.lastRefresh) {
            if let hours = shown?.report.hours { await WeatherNotifications.scheduleRainAlert(hours: hours) }
        }
        .onChange(of: locator.location) { _, location in
            guard let location, activeSavedLocation == nil else { return }
            Task { await store.load(location) }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshIfStale(forceInitial: false) }
        }
        .onChange(of: notificationsEnabled) { _, enabled in
            if enabled, let hours = shown?.report.hours {
                Task { await WeatherNotifications.scheduleRainAlert(hours: hours) }
            }
        }
        .transaction { transaction in
            if reduceAnimations { transaction.animation = nil }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: hapticTrigger)
    }

    private func refreshIfStale(forceInitial: Bool) {
        let last = UserDefaults.standard.double(forKey: "lastWeatherRefresh")
        let stale = last == 0 || Date().timeIntervalSince1970 - last > Double(autoRefreshMinutes * 60)
        guard forceInitial || stale else { return }
        guard locationMode == "gps" else {
            if let saved = activeSavedLocation ?? persistedSavedLocation {
                activeSavedLocation = saved
                Task { await store.load(CLLocation(latitude: saved.latitude, longitude: saved.longitude), placeName: saved.name) }
            }
            return
        }
        locator.request()
    }

    private func refreshWeather() {
        if let saved = activeSavedLocation ?? persistedSavedLocation, locationMode != "gps" {
            Task { await store.load(CLLocation(latitude: saved.latitude, longitude: saved.longitude), placeName: saved.name) }
        } else {
            locator.request()
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Button { showSettings = true } label: {
                Image("NeonWeatherLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 72, height: 72)
            }
            .accessibilityLabel("Settings")

            Text("NeonWeather")
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            Button {
                refreshWeather()
                if hapticsEnabled { hapticTrigger += 1 }
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 28, weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(WeatherTheme.cyan)
            }
        }
        .padding(.vertical, 7)
    }

    private func degrees(_ value: Double?) -> String {
        WeatherUnits.temperature(value)
    }

    private func currentConditions(_ source: Source, _ r: Report) -> some View {
        VStack(spacing: 2) {
            Text(store.place)
            Image(systemName: r.sky.symbol(night: r.night))
                .symbolRenderingMode(.palette)
                .foregroundStyle(WeatherTheme.cyan, WeatherTheme.pink)
                .font(.system(size: 34))
            Text(r.sky.rawValue)
            Text(degrees(r.temp))
                .font(.system(size: 76, weight: .ultraLight, design: .rounded))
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
        .readableText()
        .padding(12)
        .glassPanel()
    }

    private func hourlyForecast(_ r: Report) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("HOURLY FORECAST", systemImage: "clock.arrow.circlepath")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    ForEach(r.hours.filter { $0.date > Date().addingTimeInterval(-3600) }.prefix(12)) { hour in
                        forecastItem(
                            WeatherUnits.clock(hour.date),
                            degrees(hour.temp),
                            hour.sky.symbol(night: hour.night),
                            hour.chance
                        )
                    }
                }
            }
        }
        .readableText()
        .padding(15)
        .glassPanel()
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

    private func uvRisk(_ value: Double?) -> String {
        guard let value else { return "DAILY" }
        switch value {
        case ..<3: return "LOW RISK"
        case ..<6: return "MODERATE"
        case ..<8: return "HIGH RISK"
        case ..<11: return "VERY HIGH"
        default: return "EXTREME"
        }
    }

    private var dashboardOrder: [String] {
        let defaults = ["metricGrid", "rainTimeline", "forecastGraphs", "providerComparison", "radar", "airQuality", "sunMoon", "dailyForecast"]
        let saved = (try? JSONDecoder().decode([String].self, from: Data(dashboardOrderJSON.utf8))) ?? defaults
        return saved.filter { defaults.contains($0) } + defaults.filter { !saved.contains($0) }
    }

    private func saveDashboardOrder(_ order: [String]) {
        guard let data = try? JSONEncoder().encode(order) else { return }
        dashboardOrderJSON = String(decoding: data, as: UTF8.self)
    }

    @ViewBuilder
    private func dashboardSection(_ key: String, source: Source, report: Report) -> some View {
        if key == "metricGrid" {
            metricGrid(report)
        } else if key == "radar" {
            sectionContent(key, report).padding(14).glassPanel()
        } else {
            sectionContent(key, report).readableText().padding(14).glassPanel()
        }
    }

    @ViewBuilder
    private func sectionContent(_ key: String, _ report: Report) -> some View {
        Group {
            switch key {
            case "rainTimeline" where !report.hours.isEmpty:
                RainTimelineCard(hours: report.hours)
            case "forecastGraphs" where showForecastGraphs && !report.hours.isEmpty:
                ForecastGraphs(hours: report.hours)
            case "providerComparison" where showProviderComparison:
                ProviderComparison(results: store.results)
            case "radar" where showRadar:
                if let coordinate = activeCoordinate { RadarMapView(coordinate: coordinate) }
            case "airQuality" where showAQI:
                AirQualityCard(report: airQuality, error: airQualityError)
            case "sunMoon" where showSunMoon:
                SunMoonCard(sunrise: report.sunrise, sunset: report.sunset)
            case "dailyForecast":
                if let daily {
                    DailyForecast(days: daily.report.days, source: daily.source) { selectedDay = $0 }
                }
            default:
                EmptyView()
            }
        }
    }

    private func metricGrid(_ report: Report) -> some View {
        let keys = metricKeys.filter(isShown)
        return VStack(spacing: 4) {
            ForEach(Array(stride(from: 0, to: keys.count, by: 2)), id: \.self) { i in
                if i + 1 < keys.count {
                    HStack(spacing: 2) {
                        metricCard(keys[i], report)
                        metricCard(keys[i + 1], report)
                    }
                } else {
                    // A lone last card keeps half width and sits in the middle.
                    HStack(spacing: 2) {
                        metricCard(keys[i], report)
                        metricCard(keys[i], report)
                    }
                    .hidden()
                    .overlay {
                        GeometryReader { proxy in
                            metricCard(keys[i], report)
                                .frame(width: (proxy.size.width - 2) / 2)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private func isShown(_ key: String) -> Bool {
        switch key {
        case "precipitation": return showPrecipitationCard
        case "wind": return showWindCard
        case "sunrise": return showSunriseCard
        case "uv": return showUVCard
        case "humidity": return showHumidityCard
        case "pressure": return showPressureCard
        case "visibility": return showVisibilityCard
        default: return false
        }
    }

    private var metricKeys: [String] {
        (try? JSONDecoder().decode([String].self, from: Data(metricOrderJSON.utf8)))
            ?? ["precipitation", "wind", "sunrise", "uv", "humidity", "pressure", "visibility"]
    }

    @ViewBuilder
    private func metricCard(_ key: String, _ r: Report) -> some View {
        switch key {
        case "precipitation" where showPrecipitationCard:
            NeonWeatherCard(title: "Precipitation", value: WeatherUnits.precipitation(r.rain),
                            detail: "RECENT", symbol: "cloud.drizzle.fill")
        case "wind" where showWindCard:
            NeonWeatherCard(title: "Wind", value: WeatherUnits.wind(r.wind), detail: "SPEED",
                            symbol: "wind", accent: WeatherTheme.pink)
        case "sunrise" where showSunriseCard:
            NeonWeatherCard(title: "Sunrise", value: WeatherUnits.clockText(r.sunrise),
                            detail: "SUNSET \(WeatherUnits.clockText(r.sunset))",
                            symbol: "sun.horizon.fill", accent: WeatherTheme.pink)
        case "uv" where showUVCard:
            NeonWeatherCard(title: "UV Index", value: number(r.uv, ""), detail: uvRisk(r.uv), symbol: "sun.max.fill")
        case "humidity" where showHumidityCard:
            NeonWeatherCard(title: "Humidity", value: number(r.humidity, "%"), detail: "RELATIVE", symbol: "humidity.fill")
        case "pressure" where showPressureCard:
            NeonWeatherCard(title: "Pressure", value: WeatherUnits.pressure(r.pressure), detail: "BAROMETRIC",
                            symbol: "barometer", accent: WeatherTheme.pink)
        case "visibility" where showVisibilityCard:
            NeonWeatherCard(title: "Visibility", value: WeatherUnits.visibility(r.visibility), detail: "HORIZONTAL",
                            symbol: "eye.fill", accent: WeatherTheme.cyan)
        default:
            EmptyView()
        }
    }
}


private struct DashboardReorderDelegate: DropDelegate {
    let item: String
    @Binding var order: [String]
    @Binding var dragging: String?

    func dropEntered(info: DropInfo) {
        guard let dragging, dragging != item,
              let from = order.firstIndex(of: dragging),
              let to = order.firstIndex(of: item) else { return }
        withAnimation(.easeInOut(duration: 0.18)) {
            order.move(fromOffsets: IndexSet(integer: from), toOffset: to > from ? to + 1 : to)
        }
    }

    func performDrop(info: DropInfo) -> Bool {
        dragging = nil
        return true
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}

#Preview {
    ContentView()
}
