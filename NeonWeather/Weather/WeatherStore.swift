import CoreLocation

@MainActor
final class WeatherStore: ObservableObject {
    @Published var results: [Source: Result<Report, Error>] = [:]
    @Published var place = "LOCATING…"
    @Published var loading = false
    private var latest = UUID()

    func load(_ location: CLLocation) async {
        let request = UUID()
        latest = request
        loading = true
        results = [:]
        let marks = try? await CLGeocoder().reverseGeocodeLocation(location)
        guard latest == request else { return }
        place = (marks?.first?.locality ?? "YOUR LOCATION").uppercased()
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
        if latest == request { loading = false }
    }
}
