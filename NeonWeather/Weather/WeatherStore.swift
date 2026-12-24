import CoreLocation

@MainActor
final class WeatherStore: ObservableObject {
    @Published var results: [Source: Result<Report, Error>] = [:]
    @Published var place = "LOCATING…"
    @Published var loading = false
    @Published var lastRefresh = Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: "lastWeatherRefresh"))
    private var latest = UUID()

    init() {
        place = UserDefaults.standard.string(forKey: "cachedWeatherPlace") ?? "LOCATING…"
        guard let data = UserDefaults.standard.data(forKey: "cachedWeatherReports"),
              let cached = try? JSONDecoder().decode([String: Report].self, from: data) else { return }
        for (name, report) in cached {
            if let source = Source(rawValue: name) { results[source] = .success(report) }
        }
    }

    func load(_ location: CLLocation, placeName: String? = nil) async {
        let request = UUID()
        latest = request
        loading = true
        let marks = try? await CLGeocoder().reverseGeocodeLocation(location)
        guard latest == request else { return }
        place = (placeName ?? marks?.first?.locality ?? "YOUR LOCATION").uppercased()
        let c = location.coordinate
        await withTaskGroup(of: (Source, Result<Report, Error>).self) { group in
            for source in Source.allCases {
                group.addTask {
                    do { return (source, .success(try await WeatherService.fetch(source, at: c))) }
                    catch { return (source, .failure(error)) }
                }
            }
            for await (source, result) in group where latest == request {
                results[source] = result
            }
        }
        if latest == request {
            loading = false
            var cache: [String: Report] = [:]
            for (source, result) in results {
                if case .success(let report) = result { cache[source.rawValue] = report }
            }
            if let data = try? JSONEncoder().encode(cache), !cache.isEmpty {
                UserDefaults.standard.set(data, forKey: "cachedWeatherReports")
                UserDefaults.standard.set(place, forKey: "cachedWeatherPlace")
                let refreshedAt = Date()
                UserDefaults.standard.set(refreshedAt.timeIntervalSince1970, forKey: "lastWeatherRefresh")
                lastRefresh = refreshedAt
            }
        }
    }
}
