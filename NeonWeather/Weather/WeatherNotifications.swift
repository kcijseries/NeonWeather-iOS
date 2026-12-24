import Foundation
import UserNotifications

enum WeatherNotifications {
    static func requestPermissionIfNeeded() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .authorized { return true }
        if settings.authorizationStatus == .notDetermined {
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
        return false
    }

    static func scheduleRainAlert(hours: [Hour]) async {
        guard UserDefaults.standard.bool(forKey: "notificationsEnabled"),
              UserDefaults.standard.bool(forKey: "rainAlertsEnabled") else { return }
        let center = UNUserNotificationCenter.current()
        let permitted = await requestPermissionIfNeeded()
        guard permitted else { return }
        center.removePendingNotificationRequests(withIdentifiers: ["neonweather-rain"])
        let threshold = UserDefaults.standard.double(forKey: "rainAlertThreshold").clamped(to: 20...90, defaultValue: 50)
        guard let next = hours.first(where: { $0.date > Date() && ($0.chance ?? 0) >= threshold }) else { return }
        let content = UNMutableNotificationContent()
        content.title = "Precipitation expected"
        content.body = "There is a \(Int((next.chance ?? 0).rounded()))% chance of precipitation around \(WeatherUnits.clock(next.date))."
        content.sound = .default
        let interval = max(5, next.date.timeIntervalSinceNow - 10 * 60)
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: "neonweather-rain", content: content, trigger: trigger)
        try? await center.add(request)
    }
}
private extension Double {
    func clamped(to range: ClosedRange<Double>, defaultValue: Double) -> Double {
        self == 0 ? defaultValue : min(max(self, range.lowerBound), range.upperBound)
    }
}
