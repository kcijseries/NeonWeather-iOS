import SwiftUI

enum WeatherTheme {
    static let backgroundTop = Color(red: 0.08, green: 0.10, blue: 0.32)
    static let backgroundBottom = Color(red: 0.28, green: 0.34, blue: 0.72)
    static let card = Color(red: 0.035, green: 0.10, blue: 0.095)
    static let primaryText = Color.white
    static let secondaryText = Color.white.opacity(0.75)

    static let atmosphericBackground = LinearGradient(
        colors: [backgroundTop, backgroundBottom],
        startPoint: .top,
        endPoint: .bottom
    )
}
