# NeonWeather feature update

## Implemented in this update

- Temperature display: Celsius / Fahrenheit.
- Wind speed display: km/h / m/s / mph.
- Time display: 24-hour / 12-hour, including sunrise and sunset strings.
- Precipitation display: mm / inches.
- Pressure display: hPa / inHg / mmHg.
- Visibility display: km / miles, when supplied by a provider.
- Forecast length selection: 7 or 10 days. Open-Meteo requests 10 days; other providers may return fewer.
- Dashboard modules can be shown or hidden: forecast graphs, provider comparison, radar, air quality, sun/moon.
- Weather metric cards can be individually hidden and reordered in Settings.
- Hourly temperature and precipitation-probability charts.
- Precipitation probability timeline and next higher-probability hour.
- Provider comparison shows each provider independently and the temperature spread. No averaging is performed.
- Open-Meteo air-quality request with AQI, PM2.5, PM10 and ozone.
- RainViewer radar map with a selectable recent-frame timeline.
- Moon phase and illumination estimate, plus provider sunrise/sunset.
- Rain notification scheduling based on hourly precipitation probability and a configurable threshold.
- Haptic feedback on the dashboard refresh control and reduced-animation preference.
- Expanded source attribution in Settings.

## Important limitations

- Severe-weather warning feeds are not connected. The Settings screen says so explicitly.
- Rain notifications depend on notification permission and the selected forecast data. They are not a guarantee of rain.
- Radar availability, frame coverage and tile URLs depend on RainViewer's public service.
- Air-quality data is requested from Open-Meteo and may be unavailable for some locations.
- Moon phase/illumination is an astronomical estimate; sunrise/sunset are provider values.
- Provider availability and forecast length vary. JMA AMeDAS is observational and does not provide a forecast in this app.
- This source was syntax-parsed with Swift 6.2 on Linux. A full Xcode/iOS SDK build and on-device test have not been performed in this environment.
