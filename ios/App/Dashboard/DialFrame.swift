import SwiftUI

/// Where the light on the glass comes from. Starts at early afternoon until the sun takes over.
struct GlassLight: Equatable {
    static let day = Color(hex: 0xfff5e0), low = Color(hex: 0xffbd71), night = Color(hex: 0xbed4ff)

    var angle = -7.4          // degrees
    var x = 0.648, y = 0.27   // the glow's centre, as a share of the glass
    var opacity = 0.281
    var color = GlassLight.day
    var glossTurn = 34.0      // degrees round the needle's hub
}

extension GlassLight {
    init(_ sun: SunLight) {
        let s = sun.motion.state
        angle = s.angle
        x = (53 + s.x * 23) / 100
        y = (26 + s.y * 21) / 100
        opacity = s.power * s.fade
        glossTurn = atan2(s.x, 0.55 - s.y) * 51.6
        color = switch sun.tone {
        case .day: Self.day
        case .low: Self.low
        case .night: Self.night
        }
    }

    /// Too close to tell apart, so not worth redrawing every dial for.
    func looksLike(_ other: GlassLight) -> Bool {
        color == other.color && abs(angle - other.angle) < 0.1 && abs(x - other.x) < 0.0005 && abs(y - other.y) < 0.0005
            && abs(opacity - other.opacity) < 0.001 && abs(glossTurn - other.glossTurn) < 0.2
    }
}

/// How a dial's glass looks. Yellow dials reflect less.
struct GlassStyle {
    var background: Color?      // nil is the usual dark glass
    var sweep = (still: 0.53, moving: 0.42)
    var edge = 1.0

    static let dark = GlassStyle()
    static let trip = GlassStyle(sweep: (0.38, 0.28))
    static let revMatch = GlassStyle(background: Luce.yellow, sweep: (0.24, 0.18), edge: 0.4)
    /// The small trip dial turns red to carry a warning.
    static let warning = GlassStyle(background: Luce.red, sweep: trip.sweep)
    static let score = GlassStyle(background: Luce.yellow)
}

/// A dial's metal rim, dark glass and reflections, with the face drawn between glass and reflection.
struct DialFrame<Face: View>: View {
    /// Outer diameter in design pixels.
    let diameter: CGFloat
    let light: GlassLight
    /// -1 at the left of the console to 1 at the right: each dial catches the light slightly differently.
    let shift: Double
    let isMoving: Bool
    var style = GlassStyle.dark
    /// Width of the rim: 5, or 4 on the small dials.
    var rim: CGFloat = 5
    /// Rings the dial in red.
    var isAlert = false
    /// Replaces the glass and face while the dial turns.
    var drum: AnyView?
    @ViewBuilder let face: Face
    @Environment(\.designPixel) private var px

    private var lens: CGFloat { (diameter - 2 * rim) * px }

    var body: some View {
        ZStack {
            Rim(rimAngle: light.angle + 165, px: px, isAlert: isAlert)
            glass.frame(width: lens, height: lens)
        }
        .frame(width: diameter * px, height: diameter * px)
    }

    private var glass: some View {
        ZStack {
            if let drum { drum } else { GlassBase(px: px, color: style.background) }
            glow
            if drum == nil { face }
            sweep
            edge
        }
        // The glass fades into the rim over the last hair's breadth instead of ending in a hard line.
        .mask(RadialGradient(stops: [.init(color: .black, location: 0.986), .init(color: .clear, location: 1)], center: .center, startRadius: 0, endRadius: lens * 0.502))
        .clipShape(.circle) // the mask alone leaves a faint square
    }

    private var glow: some View {
        let size = lens * 1.12, centre = UnitPoint(x: light.x - shift * 0.09, y: light.y)
        return Canvas { context, canvas in
            context.translateBy(x: canvas.width * centre.x, y: canvas.height * centre.y)
            context.scaleBy(x: canvas.width * 0.75, y: canvas.height * 0.65)
            context.fill(Path(CGRect(x: -3, y: -3, width: 6, height: 6)), with: .radialGradient(
                Gradient(stops: [.init(color: light.color.opacity(0.2), location: 0), .init(color: light.color.opacity(0.06), location: 0.48), .init(color: light.color.opacity(0), location: 0.78)]),
                center: .zero, startRadius: 0, endRadius: 1))
        }
        .clipShape(.circle)
        .frame(width: size, height: size)
        .blur(radius: 8 * px)
        .opacity(isMoving ? 0.6 : 0.75)
        .animation(.easeInOut(duration: 1.2), value: isMoving)
        .frame(width: lens, height: lens)
    }

    /// The bright side of the curved reflection edge.
    private var sweep: some View {
        SweepShape()
            .fill(light.color.opacity(0.6))
            .frame(width: lens, height: lens)
            .rotationEffect(.degrees(light.angle + 34 + shift * 7))
            .blur(radius: 1.6 * px)
            .opacity(light.opacity * (isMoving ? style.sweep.moving : style.sweep.still))
            .animation(.easeInOut(duration: 1.2), value: isMoving)
    }

    private var edge: some View {
        let size = lens * 0.968
        return AngularGradient(stops: [
            .init(color: light.color.opacity(0), location: 0), .init(color: light.color.opacity(0.32), location: 40.0 / 360),
            .init(color: light.color.opacity(0.1), location: 80.0 / 360), .init(color: light.color.opacity(0), location: 150.0 / 360),
        ], center: .center, angle: .degrees(light.angle + 75))
            .mask(RadialGradient(stops: [.init(color: .clear, location: 0.945), .init(color: .black, location: 0.97), .init(color: .black, location: 0.982), .init(color: .clear, location: 1)],
                                 center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .blur(radius: 0.65 * px)
            .opacity(light.opacity * style.edge)
    }
}

private struct SweepShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: -600, y: -600))
        for (x, y) in [(900, -600), (900, 900), (330, 263)] { p.addLine(to: CGPoint(x: x, y: y)) }
        p.addQuadCurve(to: CGPoint(x: -25, y: 40), control: CGPoint(x: 193, y: 103))
        p.addLine(to: CGPoint(x: -600, y: -126))
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: rect.width / 300, y: rect.height / 300))
    }
}

struct GlassBase: View {
    let px: CGFloat
    let color: Color?
    var body: some View {
        GeometryReader { g in
            // Reaches the glass's far corner, as in the web design.
            let w = g.size.width, reach = w * CGFloat(2).squareRoot()
            Circle().fill(
                EllipticalGradient(stops: [.init(color: color ?? Color(hex: 0x111617), location: 0), .init(color: color ?? Color(hex: 0x030607), location: 0.82)],
                                   center: UnitPoint(x: 0.42, y: 0.32), startRadiusFraction: 0, endRadiusFraction: reach * 0.62 / w)
                    .shadow(.inner(color: .black, radius: 4.5 * px, x: 0, y: 5 * px)))
        }
    }
}

private struct Rim: View {
    let rimAngle: Double
    let px: CGFloat
    let isAlert: Bool

    private static let metal: [Gradient.Stop] = [
        .init(color: Color(hex: 0x151a1c), location: 0), .init(color: Color(hex: 0x656e6e), location: 0.14), .init(color: Color(hex: 0x2d3436), location: 0.29),
        .init(color: Color(hex: 0x101619), location: 0.49), .init(color: Color(hex: 0x78807f), location: 0.65), .init(color: Color(hex: 0x313a3d), location: 0.8), .init(color: Color(hex: 0x151a1c), location: 1),
    ]

    var body: some View {
        ZStack {
            // Shadows that seat the dial in the faceplate.
            Circle().fill(.black.opacity(0.75)).padding(8 * px).blur(radius: 11 * px).offset(y: 14 * px)
            Circle().fill(.black.opacity(0.45)).blur(radius: 3.5 * px).offset(y: 4 * px)
            Circle().fill(Color(hex: 0xc7d2ce, opacity: 0.145)).blur(radius: px).offset(y: px)
            if isAlert {
                Circle().fill(Luce.alarm.opacity(0.4)).blur(radius: 11 * px)
                Circle().fill(Luce.alarm).padding(-3 * px)
            } else {
                Circle().fill(Color(hex: 0x151b1c)).padding(-2 * px)
            }
            Circle().fill(
                AngularGradient(stops: Self.metal, center: .center, angle: .degrees(rimAngle - 90))
                    .shadow(.inner(color: Color(hex: 0x06090a), radius: px, x: 0, y: -2 * px))
                    .shadow(.inner(color: Color(hex: 0xd2dbd5, opacity: 0.27), radius: 0.5 * px, x: 0, y: px)))
            Circle().inset(by: 1.5 * px).stroke(Color(hex: 0xb3c1bb, opacity: 0.145), lineWidth: px)
            Circle().inset(by: 2.5 * px).stroke(Color(hex: 0x090e0f), lineWidth: px)
        }
    }
}
