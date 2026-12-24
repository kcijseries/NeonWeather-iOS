import SwiftUI

struct NeonWeatherCard: View {
    let title: String
    let value: String
    let detail: String
    let symbol: String

    var accent: Color = WeatherTheme.cyan

    var body: some View {
        ZStack {
            NeonHexagon()

            VStack(spacing: 7) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(accent)
                    .shadow(color: accent.opacity(0.7), radius: 8)

                Text(title.uppercased())
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.2)
                    .foregroundStyle(WeatherTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(value)
                    .font(.system(size: 27, weight: .light, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.65)
                    .lineLimit(1)
                    .shadow(color: accent.opacity(0.25), radius: 7)

                Text(detail)
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(WeatherTheme.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 18)
        }
        .aspectRatio(sqrt(3) / 2, contentMode: .fit)
    }
}
