import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            WeatherTheme.atmosphericBackground
                .ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    currentConditions
                    forecastCard
                    metricGrid
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        HStack {
            Image(systemName: "line.3.horizontal")
                .font(.title2)

            Spacer()

            Text("Sano")
                .font(.title2.weight(.medium))

            Spacer()

            Image(systemName: "ellipsis")
                .font(.title2)
        }
        .foregroundStyle(WeatherTheme.primaryText)
        .padding(.vertical, 12)
    }

    private var currentConditions: some View {
        VStack(spacing: 8) {
            Image(systemName: "sun.max.fill")
                .symbolRenderingMode(.palette)
                .foregroundStyle(.yellow)
                .font(.system(size: 34))

            Text("Clear")
                .font(.title2)

            Text("18°")
                .font(.system(size: 104, weight: .light))
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text("Feels like 17°")
                .font(.title3)

            Text("High 21° · Low 12°")
                .font(.body)
                .foregroundStyle(WeatherTheme.secondaryText)
        }
        .foregroundStyle(WeatherTheme.primaryText)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var forecastCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Label("Hourly forecast", systemImage: "clock")

            HStack(spacing: 0) {
                forecastItem("Now", "18°", "sun.max.fill")
                forecastItem("4 PM", "17°", "sun.max.fill")
                forecastItem("5 PM", "16°", "cloud.sun.fill")
                forecastItem("6 PM", "15°", "moon.stars.fill")
            }
        }
        .font(.headline)
        .foregroundStyle(WeatherTheme.primaryText)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(WeatherTheme.card, in: RoundedRectangle(cornerRadius: 30))
    }

    private func forecastItem(_ time: String, _ temperature: String, _ symbol: String) -> some View {
        VStack(spacing: 15) {
            Text(temperature)
                .font(.body.weight(.medium))

            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(.yellow)

            Text(time)
                .font(.caption)
                .foregroundStyle(WeatherTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }

    private var metricGrid: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                metricCard("Precipitation", "0 mm", "No rain expected", "cloud.drizzle")
                metricCard("Wind", "8 km/h", "From N", "wind")
            }

            HStack(spacing: 14) {
                metricCard("Sunrise & sunset", "6:48 AM", "5:02 PM", "sunrise")
                metricCard("UV index", "2", "Low", "sun.max")
            }

            HStack(spacing: 14) {
                metricCard("Humidity", "55%", "Comfortable", "humidity")
                metricCard("Pressure", "1013", "hPa", "gauge")
            }
        }
    }

    private func metricCard(
        _ title: String,
        _ value: String,
        _ detail: String,
        _ symbol: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Spacer(minLength: 4)

            Text(value)
                .font(.system(size: 29, weight: .regular))
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text(detail)
                .font(.caption)
                .foregroundStyle(WeatherTheme.secondaryText)
        }
        .foregroundStyle(WeatherTheme.primaryText)
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 165, alignment: .leading)
        .background(WeatherTheme.card, in: RoundedRectangle(cornerRadius: 28))
    }
}

#Preview {
    ContentView()
}
