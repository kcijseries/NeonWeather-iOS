import SwiftUI

struct HexagonShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width / 2, rect.height / sqrt(3))
        let center = CGPoint(x: rect.midX, y: rect.midY)

        var path = Path()

        for index in 0..<6 {
            let angle = Double(index) * .pi / 3
            let point = CGPoint(
                x: center.x + radius * cos(angle),
                y: center.y + radius * sin(angle)
            )

            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }

        path.closeSubpath()
        return path
    }
}
