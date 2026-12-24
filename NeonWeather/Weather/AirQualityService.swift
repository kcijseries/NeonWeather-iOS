import Foundation
import CoreLocation

struct AirQualityReport: Decodable {
    struct Current: Decodable {
        let time: String?
        let us_aqi: Double?
        let european_aqi: Double?
        let pm2_5: Double?
        let pm10: Double?
        let ozone: Double?
    }
    let current: Current
}

enum AirQualityService {
    static func fetch(at coordinate: CLLocationCoordinate2D) async throws -> AirQualityReport {
        let urlString = "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=\(coordinate.latitude)&longitude=\(coordinate.longitude)&current=us_aqi,european_aqi,pm2_5,pm10,ozone"
        guard let url = URL(string: urlString) else { throw URLError(.badURL) }
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("NeonWeather/1.0", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(AirQualityReport.self, from: data)
    }
}
