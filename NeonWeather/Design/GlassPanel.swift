import SwiftUI

// Rectangle with clipped corners, echoing the hexagon cards.
struct HexPanel: Shape {
    func path(in r: CGRect) -> Path {
        let c = min(18, r.height / 3)
        var p = Path()
        p.addLines([
            CGPoint(x: r.minX + c, y: r.minY), CGPoint(x: r.maxX - c, y: r.minY),
            CGPoint(x: r.maxX, y: r.minY + c), CGPoint(x: r.maxX, y: r.maxY - c),
            CGPoint(x: r.maxX - c, y: r.maxY), CGPoint(x: r.minX + c, y: r.maxY),
            CGPoint(x: r.minX, y: r.maxY - c), CGPoint(x: r.minX, y: r.minY + c)
        ])
        p.closeSubpath()
        return p
    }
}

struct GlassPanel: ViewModifier {
    @AppStorage("glassTransparency") private var transparency = 0.45

    func body(content: Content) -> some View {
        content
            .background {
                HexPanel().fill(.ultraThinMaterial).opacity(1 - transparency)
            }
            .overlay {
                HexPanel()
                    .stroke(WeatherTheme.cyan.opacity(0.55), lineWidth: 1)
                    .shadow(color: WeatherTheme.purple.opacity(0.6), radius: 6)
                    .allowsHitTesting(false)
            }
            .contentShape(HexPanel())
    }
}

extension View {
    func glassPanel() -> some View { modifier(GlassPanel()) }
    func readableText() -> some View { shadow(color: .black.opacity(0.7), radius: 2, y: 1) }
}
