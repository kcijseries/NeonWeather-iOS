import SwiftUI
import CoreLocation

struct SettingsView: View {
    let results: [Source: Result<Report, Error>]
    let selectLocation: (SavedLocation?) -> Void

    @AppStorage("source") private var choice: Source = .openMeteo
    @AppStorage("uiScale") private var scale = 1.25
    @AppStorage("temperatureUnit") private var temperatureUnit = "C"
    @AppStorage("windUnit") private var windUnit = "km/h"
    @AppStorage("timeFormat") private var timeFormat = "24h"
    @AppStorage("locationMode") private var locationMode = "gps"
    @AppStorage("savedLocationsJSON") private var savedLocationsJSON = "[]"
    @AppStorage("autoRefreshMinutes") private var autoRefreshMinutes = 30
    @AppStorage("precipUnit") private var precipUnit = "mm"
    @AppStorage("pressureUnit") private var pressureUnit = "hPa"
    @AppStorage("visibilityUnit") private var visibilityUnit = "km"
    @AppStorage("forecastDays") private var forecastDays = 10
    @AppStorage("notificationsEnabled") private var notificationsEnabled = false
    @AppStorage("rainAlertsEnabled") private var rainAlertsEnabled = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled = true
    @AppStorage("reduceAnimations") private var reduceAnimations = false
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
    @AppStorage("metricOrderJSON") private var metricOrderJSON = "[\"precipitation\",\"wind\",\"sunrise\",\"uv\",\"humidity\",\"pressure\",\"visibility\"]"
    @AppStorage("rainAlertThreshold") private var rainAlertThreshold = 50.0
    @Environment(\.dismiss) private var dismiss
    @State private var locationQuery = ""
    @State private var isSearching = false
    @State private var locationError: String?

    private var savedLocations: [SavedLocation] {
        guard let data = savedLocationsJSON.data(using: .utf8),
              let locations = try? JSONDecoder().decode([SavedLocation].self, from: data) else { return [] }
        return locations
    }

    private var typeSize: DynamicTypeSize {
        if scale >= 1.5 { return .xxxLarge }
        if scale >= 1.25 { return .xxLarge }
        return scale > 1 ? .xLarge : .large
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Temperature", selection: $temperatureUnit) {
                        Text("Celsius (°C)").tag("C")
                        Text("Fahrenheit (°F)").tag("F")
                    }
                    Picker("Wind speed", selection: $windUnit) {
                        Text("Kilometres/hour").tag("km/h")
                        Text("Metres/second").tag("m/s")
                        Text("Miles/hour").tag("mph")
                    }
                    Picker("Time format", selection: $timeFormat) {
                        Text("24-hour").tag("24h")
                        Text("12-hour").tag("12h")
                    }
                }

                Section("Location") {
                    Picker("Weather location", selection: $locationMode) {
                        Text("Use GPS location").tag("gps")
                        ForEach(savedLocations) { location in
                            Text(location.name).tag(location.id)
                        }
                    }
                    .onChange(of: locationMode) { _, mode in
                        if mode == "gps" { selectLocation(nil) }
                        else if let location = savedLocations.first(where: { $0.id == mode }) { selectLocation(location) }
                    }

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(WeatherTheme.cyan)
                        TextField("Add a town or city", text: $locationQuery)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                        Button {
                            Task { await addLocation() }
                        } label: {
                            if isSearching { ProgressView() }
                            else { Image(systemName: "plus.circle.fill").font(.title2) }
                        }
                        .disabled(locationQuery.trimmingCharacters(in: .whitespaces).isEmpty || isSearching)
                    }
                    if let locationError { Text(locationError).font(.caption).foregroundStyle(.red) }

                    ForEach(savedLocations) { location in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(location.name)
                                Text(String(format: "%.3f, %.3f", location.latitude, location.longitude))
                                    .font(.caption2).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if locationMode == location.id { Image(systemName: "checkmark.circle.fill").foregroundStyle(WeatherTheme.cyan) }
                            Button(role: .destructive) { remove(location) } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }

                Section("Additional units") {
                    Picker("Precipitation", selection: $precipUnit) {
                        Text("Millimetres (mm)").tag("mm")
                        Text("Inches (in)").tag("in")
                    }
                    Picker("Visibility", selection: $visibilityUnit) {
                        Text("Kilometres").tag("km")
                        Text("Miles").tag("mi")
                    }
                    Picker("Pressure", selection: $pressureUnit) {
                        Text("Hectopascals (hPa)").tag("hPa")
                        Text("Inches of mercury (inHg)").tag("inHg")
                        Text("Millimetres of mercury (mmHg)").tag("mmHg")
                    }
                    Picker("Forecast length", selection: $forecastDays) {
                        Text("7 days").tag(7)
                        Text("10 days").tag(10)
                    }
                }

                Section("Notifications") {
                    Toggle("Weather notifications", isOn: $notificationsEnabled)
                    Toggle("Rain and snow alerts", isOn: $rainAlertsEnabled).disabled(!notificationsEnabled)
                    Label("Severe weather warning feeds are not connected yet.", systemImage: "exclamationmark.triangle")
                        .font(.caption).foregroundStyle(.secondary)
                    VStack(alignment: .leading) {
                        Text("Rain alert threshold: \(Int(rainAlertThreshold))%")
                        Slider(value: $rainAlertThreshold, in: 20...90, step: 5)
                            .tint(WeatherTheme.cyan)
                    }
                    .disabled(!notificationsEnabled || !rainAlertsEnabled)
                    Text("Rain alerts are scheduled from forecast precipitation probability. Severe-weather alert feeds are not yet connected.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Dashboard modules") {
                    Toggle("Forecast graphs", isOn: $showForecastGraphs)
                    Toggle("Provider comparison", isOn: $showProviderComparison)
                    Toggle("Weather radar", isOn: $showRadar)
                    Toggle("Air quality", isOn: $showAQI)
                    Toggle("Sun and moon", isOn: $showSunMoon)
                    Divider()
                    Text("Weather metric cards").font(.caption.weight(.semibold))
                    Toggle("Precipitation", isOn: $showPrecipitationCard)
                    Toggle("Wind", isOn: $showWindCard)
                    Toggle("Sunrise / sunset", isOn: $showSunriseCard)
                    Toggle("UV index", isOn: $showUVCard)
                    Toggle("Humidity", isOn: $showHumidityCard)
                    Toggle("Pressure", isOn: $showPressureCard)
                    Toggle("Visibility", isOn: $showVisibilityCard)
                    Divider()
                    Text("Card order").font(.caption.weight(.semibold))
                    ForEach(metricOrder.indices, id: \.self) { index in
                        let key = metricOrder[index]
                        HStack {
                            Text(metricTitle(key))
                            Spacer()
                            Button { moveMetric(index, by: -1) } label: {
                                Image(systemName: "arrow.up").frame(width: 30, height: 30)
                            }.disabled(index == 0)
                            Button { moveMetric(index, by: 1) } label: {
                                Image(systemName: "arrow.down").frame(width: 30, height: 30)
                            }.disabled(index == metricOrder.count - 1)
                        }
                    }
                }

                Section("Interface") {
                    Toggle("Haptic feedback", isOn: $hapticsEnabled)
                    Toggle("Reduce animations", isOn: $reduceAnimations)
                }

                Section("Automatic refresh") {
                    Picker("Refresh if data is older than", selection: $autoRefreshMinutes) {
                        Text("15 minutes").tag(15)
                        Text("30 minutes").tag(30)
                        Text("60 minutes").tag(60)
                    }
                    .pickerStyle(.segmented)
                    Text("Weather refreshes when you reopen the app if the latest update is older than this interval.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("Display size") {
                    Picker("Display size", selection: $scale) {
                        Text("100%").tag(1.0)
                        Text("110%").tag(1.1)
                        Text("125%").tag(1.25)
                        Text("150%").tag(1.5)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Weather provider") {
                    ForEach(Source.allCases) { source in
                        Button { choice = source } label: { providerRow(source) }
                    }
                }

                Section("Data attribution") {
                    Text("Open-Meteo (CC BY 4.0) · Open-Meteo Air Quality · Japan Meteorological Agency (edited) · DWD via Bright Sky · wttr.in · RainViewer radar")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(WeatherTheme.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { dismiss() } }
        }
        .dynamicTypeSize(typeSize)
        .tint(WeatherTheme.cyan)
        .preferredColorScheme(.dark)
    }

    private var metricOrder: [String] {
        (try? JSONDecoder().decode([String].self, from: Data(metricOrderJSON.utf8)))
            ?? ["precipitation", "wind", "sunrise", "uv", "humidity", "pressure", "visibility"]
    }

    private func metricTitle(_ key: String) -> String {
        ["precipitation": "Precipitation", "wind": "Wind", "sunrise": "Sunrise / sunset",
         "uv": "UV index", "humidity": "Humidity", "pressure": "Pressure",
         "visibility": "Visibility"][key] ?? key
    }

    private func moveMetric(_ index: Int, by offset: Int) {
        var order = metricOrder
        let destination = index + offset
        guard order.indices.contains(index), order.indices.contains(destination) else { return }
        order.swapAt(index, destination)
        if let data = try? JSONEncoder().encode(order) {
            metricOrderJSON = String(decoding: data, as: UTF8.self)
        }
    }

    private func providerRow(_ source: Source) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(source.rawValue).foregroundStyle(.white)
                status(results[source]).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if choice == source { Image(systemName: "checkmark.circle.fill").foregroundStyle(WeatherTheme.cyan) }
        }
        .contentShape(Rectangle())
    }

    private func status(_ result: Result<Report, Error>?) -> Text {
        switch result {
        case .success(let report)?: return Text("\(WeatherUnits.temperature(report.temp)) now")
        case .failure(let error)?: return Text(error.localizedDescription)
        case nil: return Text("No recent response")
        }
    }

    @MainActor private func addLocation() async {
        isSearching = true
        locationError = nil
        defer { isSearching = false }
        do {
            let marks = try await CLGeocoder().geocodeAddressString(locationQuery)
            guard let mark = marks.first, let coordinate = mark.location?.coordinate else {
                locationError = "Couldn't find that place. Try a more specific name."
                return
            }
            let name = [mark.locality, mark.administrativeArea, mark.country].compactMap { $0 }.joined(separator: ", ")
            let location = SavedLocation(name: name.isEmpty ? locationQuery : name,
                                         latitude: coordinate.latitude, longitude: coordinate.longitude)
            var locations = savedLocations
            if !locations.contains(where: { $0.id == location.id }) { locations.append(location) }
            save(locations)
            locationMode = location.id
            selectLocation(location)
            locationQuery = ""
        } catch {
            locationError = "Location search failed: \(error.localizedDescription)"
        }
    }

    private func remove(_ location: SavedLocation) {
        let locations = savedLocations.filter { $0.id != location.id }
        save(locations)
        if locationMode == location.id {
            locationMode = "gps"
            selectLocation(nil)
        }
    }

    private func save(_ locations: [SavedLocation]) {
        guard let data = try? JSONEncoder().encode(locations) else { return }
        savedLocationsJSON = String(decoding: data, as: UTF8.self)
    }
}
