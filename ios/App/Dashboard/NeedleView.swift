import SwiftUI

/// A needle turning under a glossy black hub. Only the blade and its shadow turn.
struct NeedleView: View {
    let angle: Double
    let color: Color
    let length, width, tail: Double

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 300
            ZStack {
                HubShadow()
                Blade(length: length, width: width, tail: tail)
                    .fill(color)
                    .animation(.linear(duration: 0.15), value: color)
                    .shadow(color: .black.opacity(0.733), radius: k, x: k, y: 3 * k)
                    .rotationEffect(.degrees(angle))
            }
        }
    }

    private struct HubShadow: View {
        var body: some View {
            DialCanvas { c in
                let p = CGPoint(x: 151, y: 152.2)
                c.fill(circle(p, 14.5), with: .radialGradient(Gradient(stops: [.init(color: .black.opacity(0.65), location: 0.5), .init(color: .black.opacity(0), location: 1)]), center: p, startRadius: 0, endRadius: 14.5))
            }
        }
    }
}

struct NeedleHub: View {
    let light: GlassLight

    var body: some View {
        let shine = 0.3 + light.opacity * 0.7, light = light
        DialCanvas { c in
            let dome = CGPoint(x: 150, y: 150 - 0.06 * 21.2)
            c.fill(circle(Dial.centre, 10.6), with: .radialGradient(Gradient(stops: [.init(color: Color(hex: 0x1d2221), location: 0), .init(color: Color(hex: 0x090b0b), location: 0.65), .init(color: .black, location: 1)]), center: dome, startRadius: 0, endRadius: 0.56 * 21.2))
            c.stroke(circle(Dial.centre, 10.6), with: .color(.black), lineWidth: 0.7)
            c.clip(to: circle(Dial.centre, 10.3))
            c.translateBy(x: 150, y: 150)
            c.rotate(by: .degrees(light.glossTurn))
            c.translateBy(x: -150, y: -150)
            c.opacity = shine
            c.fill(Path(ellipseIn: CGRect(x: 142.1, y: 139.8, width: 15.8, height: 9.4)), with: .linearGradient(
                Gradient(stops: [.init(color: light.color.opacity(0.936), location: 0), .init(color: light.color.opacity(0.26), location: 0.55), .init(color: light.color.opacity(0.026), location: 1)]),
                startPoint: CGPoint(x: 150, y: 139.8), endPoint: CGPoint(x: 150, y: 149.2)))
            let glint = CGPoint(x: 150, y: 143.3)
            c.opacity = min(1, shine * 1.3)
            c.fill(circle(glint, 2.5), with: .radialGradient(
                Gradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0.9), location: 0.38), .init(color: light.color.opacity(0.35), location: 0.6), .init(color: light.color.opacity(0), location: 1)]),
                center: glint, startRadius: 0, endRadius: 2.5))
        }
    }
}

private func circle(_ p: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)) }

private struct Blade: Shape {
    let length, width, tail: Double

    func path(in rect: CGRect) -> Path {
        let end = 150 + max(tail, 15), tip = 150 - length
        var p = Path()
        p.move(to: CGPoint(x: 150 - width * 0.65, y: end))
        p.addLine(to: CGPoint(x: 144.6, y: 150))
        p.addLine(to: CGPoint(x: 150 - width, y: 127))
        p.addLine(to: CGPoint(x: 149, y: tip))
        p.addQuadCurve(to: CGPoint(x: 151, y: tip), control: CGPoint(x: 150, y: tip - 2))
        p.addLine(to: CGPoint(x: 150 + width, y: 127))
        p.addLine(to: CGPoint(x: 155.4, y: 150))
        p.addLine(to: CGPoint(x: 150 + width * 0.65, y: end))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 300, y: rect.width / 300))
    }
}
