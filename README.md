# Pixel Weather — iOS

Independent SwiftUI recreation inspired by the supplied Pixel Weather references.

## Project structure

- `PixelWeather/App` — app entry point
- `PixelWeather/Design` — visual theme and design components
- `PixelWeather/Dashboard` — main dashboard
- `PixelWeather/Weather` — weather providers and models
- `PixelWeather/Location` — location services and saved locations
- `PixelWeather/Details` — detailed weather screens
- `PixelWeather/Settings` — app settings
- `Tests` — automated tests
- `Resources` — original project assets

## Build

The Xcode project is generated from `project.yml` using XcodeGen.
An Xcode installation on macOS is required to build and run the iOS app.

Weather values in the initial dashboard are sample data, not live observations.
