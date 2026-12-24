import SwiftUI
import MapKit

struct RadarMapView: View {
    let coordinate: CLLocationCoordinate2D
    @State private var frames: [RadarFrame] = []
    @State private var selectedFrame = 0
    @State private var error: String?
    @State private var loading = true
    private var frame: RadarFrame? {
        guard !frames.isEmpty else { return nil }
        return frames[min(max(selectedFrame, 0), frames.count - 1)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("PRECIPITATION RADAR", systemImage: "dot.radiowaves.left.and.right")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(WeatherTheme.cyan)
                Spacer()
                if loading { ProgressView().tint(WeatherTheme.cyan) }
            }
            if let frame {
                RadarMap(coordinate: coordinate, tileURL: frame.tileURL)
                    .frame(height: 245)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                HStack {
                    Text("RainViewer · \(WeatherUnits.clock(frame.time))")
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .font(.caption2).foregroundStyle(WeatherTheme.secondaryText)
                    Spacer()
                    if frames.count > 1 {
                        Button {
                            selectedFrame = max(0, selectedFrame - 1)
                        } label: { Image(systemName: "backward.fill") }
                        .disabled(selectedFrame == 0)
                        Button {
                            selectedFrame = min(frames.count - 1, selectedFrame + 1)
                        } label: { Image(systemName: "forward.fill") }
                        .disabled(selectedFrame >= frames.count - 1)
                    }
                }
                Slider(value: Binding(
                    get: { Double(selectedFrame) },
                    set: { selectedFrame = Int($0.rounded()) }
                ), in: 0...Double(max(frames.count - 1, 0)), step: 1)
                .tint(WeatherTheme.cyan)
                .disabled(frames.count < 2)
            } else if let error {
                Text(error).font(.caption).foregroundStyle(WeatherTheme.secondaryText)
            }
        }
        .task { await load() }
    }

    private func load() async {
        defer { loading = false }
        do {
            let url = URL(string: "https://api.rainviewer.com/public/weather-maps.json")!
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let payload = try JSONDecoder().decode(RainViewerPayload.self, from: data)
            guard !payload.radar.past.isEmpty else { throw URLError(.cannotParseResponse) }
            frames = payload.radar.past.suffix(8).map {
                RadarFrame(path: $0.path, host: payload.host, time: Date(timeIntervalSince1970: TimeInterval($0.time)))
            }
            selectedFrame = max(frames.count - 1, 0)
        } catch {
            self.error = "Radar is temporarily unavailable: \(error.localizedDescription)"
        }
    }
}

private struct RainViewerPayload: Decodable {
    struct Radar: Decodable {
        struct Item: Decodable { let time: Int; let path: String }
        let past: [Item]
    }
    let host: String
    let radar: Radar
}
private struct RadarFrame: Identifiable {
    var id: Int { Int(time.timeIntervalSince1970) }
    let path: String
    let host: String
    let time: Date
    var tileURL: String { "\(host)\(path)/256/{z}/{x}/{y}/2/1_1.png" }
}

private struct RadarMap: UIViewRepresentable {
    let coordinate: CLLocationCoordinate2D
    let tileURL: String
    func makeUIView(context: Context) -> MKMapView {
        let map = MKMapView()
        map.delegate = context.coordinator
        map.mapType = .mutedStandard
        map.isRotateEnabled = false
        map.isPitchEnabled = false
        map.showsCompass = true
        map.setRegion(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 2.2, longitudeDelta: 2.2)), animated: false)
        return map
    }
    func updateUIView(_ map: MKMapView, context: Context) {
        guard context.coordinator.lastURL != tileURL else { return }
        context.coordinator.lastURL = tileURL
        map.removeOverlays(map.overlays.filter { $0 is MKTileOverlay })
        let overlay = MKTileOverlay(urlTemplate: tileURL)
        overlay.canReplaceMapContent = false
        overlay.maximumZ = 7
        map.addOverlay(overlay, level: .aboveLabels)
        map.setRegion(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 2.2, longitudeDelta: 2.2)), animated: false)
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    final class Coordinator: NSObject, MKMapViewDelegate {
        var lastURL: String?

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let tiles = overlay as? MKTileOverlay {
                let renderer = MKTileOverlayRenderer(tileOverlay: tiles)
                renderer.alpha = 0.75
                return renderer
            }
            return MKOverlayRenderer(overlay: overlay)
        }
    }
}
