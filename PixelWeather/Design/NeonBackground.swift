import SwiftUI

struct NeonBackground: View {
    var body: some View {
        ZStack {
            WeatherTheme.background

            RadialGradient(
                colors: [WeatherTheme.purple.opacity(0.28), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 430
            )

            RadialGradient(
                colors: [WeatherTheme.pink.opacity(0.17), .clear],
                center: .bottomLeading,
                startRadius: 0,
                endRadius: 350
            )

            RadialGradient(
                colors: [WeatherTheme.cyan.opacity(0.09), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 300
            )

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.35)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}
