import SwiftUI

struct NeonHexagon: View {
    var fill: Color = WeatherTheme.panel
    var lineWidth: CGFloat = 1.5

    var body: some View {
        ZStack {
            HexagonShape()
                .fill(fill)

            HexagonShape()
                .stroke(
                    WeatherTheme.purple.opacity(0.8),
                    lineWidth: lineWidth + 3
                )
                .blur(radius: 9)

            HexagonShape()
                .stroke(
                    LinearGradient(
                        colors: [
                            WeatherTheme.cyan,
                            WeatherTheme.purple,
                            WeatherTheme.pink
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: lineWidth
                )
                .shadow(color: WeatherTheme.cyan.opacity(0.45), radius: 5)
                .shadow(color: WeatherTheme.pink.opacity(0.3), radius: 9)
        }
    }
}
