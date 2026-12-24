import SwiftUI

struct ContentView: View {
    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        ZStack {
            NeonBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    header
                    currentConditions
                    hourlyForecast
                    metricGrid
                }
                .padding(.horizontal, 12)
                .padding(.top, 8)
                .padding(.bottom, 35)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image("NeonWeatherLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 58, height: 58)

            VStack(alignment: .leading, spacing: 3) {
                Text("NEON")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(.white)

                Text("WEATHER SYSTEM")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(WeatherTheme.cyan)
            }

            Spacer()

            Image(systemName: "ellipsis")
                .font(.title2)
                .foregroundStyle(WeatherTheme.cyan)
        }
        .padding(.vertical, 7)
    }

    private var currentConditions: some View {
        VStack(spacing: 5) {
            Text("SANO // TOCHIGI")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(2)
                .foregroundStyle(WeatherTheme.cyan)

            Image(systemName: "sun.max.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.yellow, WeatherTheme.pink)
                .font(.system(size: 37))
                .shadow(color: WeatherTheme.pink.opacity(0.6), radius: 12)
                .padding(.top, 9)

            Text("CLEAR SKY")
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(3)
                .foregroundStyle(WeatherTheme.secondaryText)

            Text("18°")
                .font(.system(size: 100, weight: .ultraLight, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: WeatherTheme.cyan.opacity(0.25), radius: 18)

            Text("FEELS LIKE 17°")
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.cyan)

            Text("HIGH 21°  /  LOW 12°")
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.secondaryText)
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var hourlyForecast: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("HOURLY FORECAST", systemImage: "clock")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(1)
                    .foregroundStyle(WeatherTheme.cyan)

                Spacer()

                Text("NEXT 6 HOURS")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundStyle(WeatherTheme.secondaryText)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 18) {
                    forecastItem("NOW", "18°", "sun.max.fill")
                    forecastItem("16:00", "17°", "sun.max.fill")
                    forecastItem("17:00", "16°", "cloud.sun.fill")
                    forecastItem("18:00", "15°", "moon.stars.fill")
                    forecastItem("19:00", "14°", "moon.fill")
                    forecastItem("20:00", "13°", "moon.fill")
                }
            }
        }
        .padding(15)
        .background(
            WeatherTheme.panel.opacity(0.8),
            in: RoundedRectangle(cornerRadius: 15)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 15)
                .stroke(WeatherTheme.cyan.opacity(0.3), lineWidth: 1)
        }
        .shadow(color: WeatherTheme.purple.opacity(0.2), radius: 12)
    }

    private func forecastItem(
        _ time: String,
        _ temperature: String,
        _ symbol: String
    ) -> some View {
        VStack(spacing: 9) {
            Text(time)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(WeatherTheme.secondaryText)

            Image(systemName: symbol)
                .font(.system(size: 19))
                .foregroundStyle(.yellow)

            Text(temperature)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private var metricGrid: some View {
        VStack(spacing: 4) {
            HStack {
                Text("WEATHER MODULES")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(WeatherTheme.pink)

                Spacer()

                Text("SYSTEM / 06")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(WeatherTheme.secondaryText)
            }
            .padding(.horizontal, 8)

            LazyVGrid(columns: columns, spacing: -4) {
                NeonWeatherCard(
                    title: "Precipitation",
                    value: "0 mm",
                    detail: "NO RAIN EXPECTED",
                    symbol: "cloud.drizzle",
                    accent: WeatherTheme.cyan
                )

                NeonWeatherCard(
                    title: "Wind",
                    value: "8 km/h",
                    detail: "FROM NORTH",
                    symbol: "wind",
                    accent: WeatherTheme.pink
                )

                NeonWeatherCard(
                    title: "Sunrise",
                    value: "06:48",
                    detail: "SUNSET 17:02",
                    symbol: "sunrise",
                    accent: WeatherTheme.pink
                )

                NeonWeatherCard(
                    title: "UV Index",
                    value: "2",
                    detail: "LOW",
                    symbol: "sun.max",
                    accent: WeatherTheme.cyan
                )

                NeonWeatherCard(
                    title: "Humidity",
                    value: "55%",
                    detail: "COMFORTABLE",
                    symbol: "humidity",
                    accent: WeatherTheme.cyan
                )

                NeonWeatherCard(
                    title: "Pressure",
                    value: "1013",
                    detail: "hPa",
                    symbol: "gauge",
                    accent: WeatherTheme.pink
                )
            }
        }
    }
}

#Preview {
    ContentView()
}
