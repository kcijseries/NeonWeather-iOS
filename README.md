# NeonWeather

**A location-aware iOS weather app with a neon cyberpunk interface, live weather data, customisable dashboards and multiple independent weather providers.**

NeonWeather combines practical weather information with a distinctive visual design inspired by NeonPlayer. Built with SwiftUI, it features a dark interface, neon cyan/pink/purple accents, hexagonal weather cards and translucent glass panels.

The app retrieves weather information from multiple public services, allowing users to choose their preferred provider and compare independently reported conditions.

Check releases for an unsigned IPA to sideload as well as the source.

---
## Screenshots

<img width="292" height="633" alt="IMG_0041" src="https://github.com/user-attachments/assets/0a4ba0fb-f840-4056-9efd-ccf04f498c9d" />
<img width="292" height="633" alt="IMG_0043" src="https://github.com/user-attachments/assets/addb6ad8-850a-4c2b-9f3a-f28651fc54fb" />
<img width="292" height="633" alt="IMG_0042" src="https://github.com/user-attachments/assets/56a24c10-5caf-4999-86fc-c2866ededa92" />



## Features

### 🌦️ Weather information

- Current temperature and weather conditions.
- Weather condition icons with day/night variations.
- Feels-like temperature.
- Daily high and low temperatures.
- Current humidity.
- Wind speed.
- Recent precipitation.
- Atmospheric pressure.
- Visibility, when provided by the selected source.
- UV index and associated risk category.
- Sunrise and sunset times.
- Location name and weather-source attribution.

### 🕒 Hourly forecast

- Horizontally scrolling hourly forecast.
- Up to 12 upcoming hourly entries displayed.
- Forecast temperature for each hour.
- Weather condition icons.
- Precipitation probability.
- Localised time display using the selected 12-hour or 24-hour format.

### 📅 Daily forecast

- Multi-day weather forecast.
- Selectable 7-day or 10-day forecast length.
- Daily weather conditions.
- Forecast high and low temperatures.
- Precipitation probability.
- Daily forecast details in a separate view.
- Additional daily information where supported by the provider.

Forecast availability and length depend on the selected weather provider.

### 📈 Forecast graphs

- Hourly temperature trend chart.
- Up to 24 hours of forecast temperature data.
- Area and line visualisation.
- Individual data points for easier reading.
- Temperature units follow the selected Celsius or Fahrenheit setting.

### 🌧️ Precipitation outlook

- Hourly precipitation probability timeline.
- Visual probability indicators.
- Identification of the next forecast period reaching a 40% precipitation probability.
- Estimated time of the next higher-probability precipitation period.
- Clear indication that precipitation probabilities are forecasts, not guarantees.

### 🗺️ Weather radar

- Integrated RainViewer precipitation radar.
- MapKit-based map display.
- Recent radar frame selection.
- Timeline slider for navigating available frames.
- Previous/next frame controls.
- Map centred on the active location.

Radar coverage and availability depend on the RainViewer service.

### 🌫️ Air quality

Air-quality information is retrieved separately using the Open-Meteo Air Quality service.

Available measurements include:

- Air Quality Index (AQI).
- PM2.5.
- PM10.
- Ozone.
- AQI category descriptions.

Air-quality information may not be available for every location.

### ☀️ Sun and moon

- Sunrise time.
- Sunset time.
- Estimated current moon phase.
- Estimated lunar illumination.
- Moon-phase descriptions, including new moon, first quarter, full moon and last quarter.

Moon phase and illumination are calculated estimates. Sunrise and sunset values come from the weather provider.

### 🔄 Multiple weather providers

NeonWeather supports four independent weather sources:

| Provider | Coverage / purpose |
|---|---|
| Open-Meteo | Primary global weather and forecast provider |
| JMA AMeDAS | Japanese meteorological observations |
| Bright Sky | Weather data from Germany's DWD service |
| wttr.in | Additional weather and forecast source |

The application requests data from the available providers independently.

- Choose which provider supplies the displayed weather.
- View provider responses in the comparison section.
- Compare reported temperatures.
- See the temperature spread between responding providers.
- No averaging or blending of provider temperatures is performed.
- Provider-specific data limitations are retained rather than silently replaced with invented values.

**JMA AMeDAS is observation-only in this implementation.** It uses the nearest available reporting station and does not provide the app with an hourly or multi-day forecast.

### 📍 Location management

- GPS-based current location.
- Location permission handling.
- Automatic reverse geocoding to identify the current town or city.
- Search for towns and cities by name.
- Save additional locations.
- Switch between GPS and saved locations.
- Remove saved locations.
- Weather requests use the selected location's coordinates.

### 🔔 Weather notifications

- Optional local weather notifications.
- Rain and snow probability alerts.
- Configurable precipitation probability threshold.
- Threshold adjustable between 20% and 90%.
- Notification permission handling.
- Alerts scheduled using the selected forecast data.

Rain notifications are based on forecast precipitation probability. They are not guaranteed warnings of actual rainfall.

Severe-weather warning feeds are not currently connected.

---

## Customisation

### Dashboard layout

NeonWeather provides a customisable dashboard.

- Long-press and drag dashboard sections to change their order.
- Reorder the metric cards section and other dashboard modules.
- Dashboard order is saved between launches.
- The main current-weather display and hourly forecast remain at the top.
- Weather information cards appear directly beneath the hourly forecast by default.

### Dashboard modules

The following sections can be enabled or disabled in Settings:

- Forecast graphs.
- Provider comparison.
- Weather radar.
- Air quality.
- Sun and moon.

Individual weather metric cards can also be enabled or disabled:

- Precipitation.
- Wind.
- Sunrise and sunset.
- UV index.
- Humidity.
- Pressure.
- Visibility.

### Display appearance

- Dark interface.
- Neon cyan, pink and purple colour palette.
- Hexagonal weather card design.
- Translucent glass panels.
- Background image on the main weather screen.
- Adjustable glass transparency.
- Main dashboard display scaling:
  - 100%
  - 110%
  - 125%

The default dashboard scale is 125%.

### Units and time

**Measurement system**

- Metric.
- Imperial.

**Temperature**

- Celsius.
- Fahrenheit.

Temperature selection is independent of the measurement system.

| Measurement | Metric | Imperial |
|---|---|---|
| Temperature | °C | °F |
| Wind speed | km/h | mph |
| Precipitation | mm | inches |
| Pressure | hPa | inHg |
| Visibility | km | miles |

**Time format**

- 24-hour.
- 12-hour.

### Interface preferences

- Haptic feedback.
- Reduced animations.
- Adjustable glass transparency.
- Automatic refresh interval.

### Automatic refresh

Weather data is refreshed when the app becomes active if the latest successful refresh is older than the configured interval.

Available intervals:

- 15 minutes.
- 30 minutes.
- 60 minutes.

Previously retrieved weather reports and the last known location are cached locally to help preserve useful information between launches.

---

## Design

NeonWeather uses a visual style inspired by the NeonPlayer project.

The interface combines:

- Deep midnight-purple and black backgrounds.
- Neon cyan highlights.
- Pink and purple accent lighting.
- Hexagonal card geometry.
- Frosted-glass panels.
- High-contrast weather information.
- A custom application logo and background artwork.

The main weather screen uses a static background image behind the scrolling dashboard, while individual sections use translucent materials to create a layered glass effect.

---

## Weather data and services

NeonWeather uses public weather services rather than proprietary Google weather APIs.

| Service | Usage |
|---|---|
| [Open-Meteo](https://open-meteo.com/) | Current conditions, hourly and daily forecasts |
| [Open-Meteo Air Quality](https://open-meteo.com/en/docs/air-quality-api) | AQI and pollutant information |
| [Japan Meteorological Agency](https://www.jma.go.jp/jma/en/) | AMeDAS observations |
| [Bright Sky](https://brightsky.dev/) | DWD weather data |
| [wttr.in](https://wttr.in/) | Additional weather information |
| [RainViewer](https://www.rainviewer.com/) | Precipitation radar tiles and frames |

Weather information is subject to the coverage, update frequency, availability and limitations of each external service.

The app does not average provider results into a synthetic forecast.

---

## Requirements

- iOS 17.0 or later.
- iPhone.
- Internet connection for live weather data.
- Location permission for automatic GPS-based weather.
- Notification permission if weather notifications are enabled.

NeonWeather is currently configured for portrait orientation.

---

## Building from source

NeonWeather is written in Swift and SwiftUI.

### Requirements

- macOS.
- Xcode with the iOS SDK.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen).

### Generate the Xcode project

Clone the repository:

```bash
git clone https://github.com/kcijseries/NeonWeather-iOS.git
cd NeonWeather-iOS
```

Install XcodeGen if it is not already installed:

```bash
brew install xcodegen
```

Generate the Xcode project:

```bash
xcodegen generate
```

Open the generated project:

```bash
open NeonWeather.xcodeproj
```

Select the NeonWeather scheme and build for your preferred iPhone simulator or connected device.

### GitHub Actions build

The repository includes a GitHub Actions workflow that automatically builds an unsigned iOS IPA.

The workflow:

1. Checks out the repository.
2. Installs XcodeGen.
3. Generates the Xcode project.
4. Builds the Release configuration for iOS.
5. Packages the application into an IPA.
6. Uploads the IPA as a workflow artifact.

Builds are triggered by pushes to `main`, pull requests targeting `main`, and manual workflow dispatches.

The workflow uses an Intel macOS runner (`macos-15-intel`) and disables code signing.

**The resulting IPA is unsigned.** It must be signed using an appropriate signing method before normal installation on an iPhone.

---

## Current limitations

A few features depend on external services and have important limitations:

- Severe-weather warning feeds are not connected.
- Rain notifications depend on forecast data and notification permissions.
- RainViewer radar availability and historical frame coverage can change.
- Air-quality data may not be available for every location.
- Moon phase and illumination are estimates.
- Sunrise and sunset availability depends on the selected provider.
- JMA AMeDAS provides observations only, not forecasts.
- Other providers may return fewer forecast days than requested.
- Weather providers can occasionally be unavailable or return incomplete data.

NeonWeather displays available provider data without pretending that missing information is available.

---

## Technology

- Swift
- SwiftUI
- Core Location
- MapKit
- Swift Charts
- User Notifications
- URLSession
- Codable / JSON
- XcodeGen
- GitHub Actions

---

## Project

**NeonWeather**  
GitHub: https://github.com/kcijseries/NeonWeather-iOS

Developed by [@kcijseries](https://github.com/kcijseries).

---

*NeonWeather is an independent weather application. It is not affiliated with Google, the Japan Meteorological Agency, DWD, Open-Meteo or RainViewer.*
