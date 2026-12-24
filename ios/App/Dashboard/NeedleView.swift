import SwiftUI

/// A needle with a ridge along its length: the side turned to the light shines and the other falls into shade.
/// Its parts are drawn once; only turning, and the balance between the two sides, changes after that.
struct NeedleView: View {
    let angle: Double
    let color: Color
    let light: GlassLight
    /// Pointing straight up, in the dial's 300 × 300 space.
    let blade: Path

    /// Wide enough for the blade and its shadow; the rest of the dial is left out.
    private static let strip = 40.0

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 300, turned = Angle.degrees(angle)
            // 1 when the light falls squarely on the right side, -1 on the left.
            let side = sin((light.glossTurn - angle) * .pi / 180), shine = 0.5 + light.opacity * 0.7
            ZStack {
                // Falls down the dial whichever way the needle points.
                part(k) { Shadow(blade: blade).equatable() }.rotationEffect(turned).offset(x: k, y: 3.2 * k)
                ZStack {
                    part(k) { Outline(blade: blade).fill(color).animation(.linear(duration: 0.15), value: color) }
                    part(k) { Side(blade: blade, isRight: true, color: .white).equatable() }.opacity(max(0, side) * 0.42 * shine)
                    part(k) { Side(blade: blade, isRight: false, color: .black).equatable() }.opacity(max(0, side) * 0.34)
                    part(k) { Side(blade: blade, isRight: false, color: .white).equatable() }.opacity(max(0, -side) * 0.42 * shine)
                    part(k) { Side(blade: blade, isRight: true, color: .black).equatable() }.opacity(max(0, -side) * 0.34)
                }
                .rotationEffect(turned)
            }
            .frame(width: g.size.width, height: g.size.width)
        }
    }

    private func part(_ k: Double, @ViewBuilder _ content: () -> some View) -> some View { content().frame(width: Self.strip * k, height: 300 * k) }

    /// Moves the drawing into the narrow strip.
    private static func fit(_ blade: Path, _ size: CGSize) -> Path {
        let k = size.height / 300
        return blade.applying(CGAffineTransform(translationX: strip / 2 - 150, y: 0).concatenating(CGAffineTransform(scaleX: k, y: k)))
    }

    private struct Outline: Shape {
        let blade: Path
        func path(in rect: CGRect) -> Path { NeedleView.fit(blade, rect.size) }
    }

    private struct Shadow: View, Equatable {
        let blade: Path
        var body: some View {
            Canvas { c, size in
                c.addFilter(.blur(radius: 1.3 * size.height / 300))
                c.fill(NeedleView.fit(blade, size), with: .color(.black.opacity(0.7)))
            }
        }
    }

    private struct Side: View, Equatable {
        let blade: Path
        let isRight: Bool
        let color: Color
        var body: some View {
            Canvas { c, size in
                c.clip(to: Path(CGRect(x: isRight ? size.width / 2 : 0, y: 0, width: size.width / 2, height: size.height)))
                c.fill(NeedleView.fit(blade, size), with: .color(color))
            }
        }
    }

    static func blade(length: Double, width: Double, tail: Double) -> Path {
        let end = 150 + max(tail, 15), tip = 150 - length
        return Path { p in
            p.move(to: CGPoint(x: 150 - width * 0.65, y: end))
            p.addLine(to: CGPoint(x: 144.6, y: 150))
            p.addLine(to: CGPoint(x: 150 - width, y: 127))
            p.addLine(to: CGPoint(x: 149, y: tip))
            p.addQuadCurve(to: CGPoint(x: 151, y: tip), control: CGPoint(x: 150, y: tip - 2))
            p.addLine(to: CGPoint(x: 150 + width, y: 127))
            p.addLine(to: CGPoint(x: 155.4, y: 150))
            p.addLine(to: CGPoint(x: 150 + width * 0.65, y: end))
            p.closeSubpath()
        }
    }
}

/// The soft shadow round the hub of the speed and RPM needles.
struct HubShadow: View {
    var body: some View {
        DialCanvas { c in
            let p = CGPoint(x: 151, y: 152.2)
            c.fill(circle(p, 14.5), with: .radialGradient(Gradient(stops: [.init(color: .black.opacity(0.65), location: 0.5), .init(color: .black.opacity(0), location: 1)]), center: p, startRadius: 0, endRadius: 14.5))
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
