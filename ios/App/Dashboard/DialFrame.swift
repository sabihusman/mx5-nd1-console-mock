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
    var background: Color?      // nil is the usual glass
    var sweep = (still: 0.53, moving: 0.42)
    var edge = 1.0
    /// The Light theme's pale glass reflects much less.
    var lightSweep = (still: 0.17, moving: 0.17)
    var lightBackground: Color?
    /// Keeps its dark glass in the Light theme.
    var staysDark = false

    static let dark = GlassStyle()
    static let trip = GlassStyle(sweep: (0.38, 0.28), lightSweep: (0.17, 0.28))
    static let revMatch = GlassStyle(background: Luce.Lamp.yellow, sweep: (0.24, 0.18), edge: 0.4, lightSweep: (0.16, 0.18))
    static let power = GlassStyle(lightBackground: Color(hex: 0x111a1b), staysDark: true)
    /// The small trip dial turns red to carry a warning.
    static let warning = GlassStyle(background: Luce.red, sweep: trip.sweep, lightSweep: trip.lightSweep)
    static let score = GlassStyle(background: Luce.Lamp.yellow)
}

/// A dial's metal rim, dark glass and reflections, with the face drawn between glass and reflection.
struct DialFrame<Face: View>: View {
    /// Outer diameter in design pixels.
    let diameter: CGFloat
    let feed: DialFeed
    /// -1 at the left of the console to 1 at the right: each dial catches the light slightly differently.
    let shift: Double
    var style = GlassStyle.dark
    /// Width of the rim: 5, or 4 on the small dials.
    var rim: CGFloat = 5
    /// Rings the dial in red.
    var isAlert = false
    /// Replaces the glass and face while the dial turns.
    var drum: AnyView?
    @ViewBuilder let face: Face
    @Environment(\.designPixel) private var px
    @Environment(\.colorScheme) private var scheme

    private var isLight: Bool { scheme == .light }
    private var lens: CGFloat { (diameter - 2 * rim) * px }

    var body: some View {
        ZStack {
            Seat(px: px, isAlert: isAlert, scheme: scheme).equatable().padding(-Seat.reach * px)
            glass.frame(width: lens, height: lens).clipShape(.circle)
            // Over the glass, so that its soft inner edge hides where the two meet.
            TurningRim(feed: feed, px: px, rim: rim, scheme: scheme)
            RimBevel(px: px, rim: rim, scheme: scheme).equatable()
        }
        .frame(width: diameter * px, height: diameter * px)
    }

    private var glass: some View {
        ZStack {
            if let drum { drum } else { GlassBase(px: px, style: style) }
            Glare(feed: feed, lens: lens, shift: shift, isLight: isLight)
            if drum == nil { face }
            Reflections(feed: feed, lens: lens, px: px, shift: shift, style: style, isLight: isLight)
        }
    }
}

// Everything that follows the sun reads the light for itself, so that the rest of the dial is left alone. The parts are
// drawn once and only moved after that.

private struct TurningRim: View {
    let feed: DialFeed
    let px, rim: CGFloat
    let scheme: ColorScheme
    var body: some View { RimMetal(px: px, rim: rim, scheme: scheme).equatable().rotationEffect(.degrees(feed.light.angle + 75)) }
}

/// Under the lettering: light spreading through the glass.
private struct Glare: View {
    let feed: DialFeed
    let lens: CGFloat
    let shift: Double
    let isLight: Bool
    var body: some View {
        let light = feed.light, isMoving = feed.isMoving, size = lens * 1.12
        Glow(color: light.color).equatable()
            .frame(width: size * 1.17, height: size * 1.014)
            .offset(x: (light.x - shift * 0.09 - 0.5) * size, y: (light.y - 0.5) * size)
            .opacity(isMoving ? 0.6 : isLight ? light.opacity * 0.24 : 0.75)
            .animation(.easeInOut(duration: 1.2), value: isMoving)
            .frame(width: lens, height: lens)
    }
}

/// Over the lettering: the bright side of a curved edge, and a thin arc just inside the rim.
private struct Reflections: View {
    let feed: DialFeed
    let lens, px: CGFloat
    let shift: Double
    let style: GlassStyle
    let isLight: Bool
    var body: some View {
        let light = feed.light, isMoving = feed.isMoving, strength = isLight ? style.lightSweep : style.sweep
        ZStack {
            Sweep(color: light.color, softness: (isLight ? 5 : 2.2) * px).equatable()
                .frame(width: lens * Sweep.margin, height: lens * Sweep.margin)
                .rotationEffect(.degrees(light.angle + 34 + shift * 7))
                .opacity(light.opacity * (isMoving ? strength.moving : strength.still))
                .animation(.easeInOut(duration: 1.2), value: isMoving)
                .frame(width: lens, height: lens)
            Edge(color: light.color).equatable()
                .frame(width: lens * 0.968, height: lens * 0.968)
                .rotationEffect(.degrees(light.angle + 75))
                .opacity(light.opacity * (isLight ? 0.3 : style.edge))
        }
    }
}

private struct Glow: View, Equatable {
    let color: Color
    var body: some View {
        EllipticalGradient(stops: [.init(color: color.opacity(0.2), location: 0), .init(color: color.opacity(0.06), location: 0.615), .init(color: color.opacity(0), location: 1)],
                           center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
    }
}

/// Brightest along its curved edge and thinning out towards the rim, as light spreads over curved glass.
private struct Sweep: View, Equatable {
    let color: Color
    let softness: CGFloat
    /// Drawn a little larger than the glass, so its softened border stays out of sight.
    static let margin = 1.1

    var body: some View {
        Canvas { c, size in
            let k = size.width / 300 / Self.margin
            c.scaleBy(x: k, y: k)
            c.translateBy(x: 150 * (Self.margin - 1), y: 150 * (Self.margin - 1))
            c.addFilter(.blur(radius: softness))
            c.fill(Path { p in
                p.move(to: CGPoint(x: -600, y: -600))
                for (x, y) in [(900, -600), (900, 900), (330, 263)] { p.addLine(to: CGPoint(x: x, y: y)) }
                p.addQuadCurve(to: CGPoint(x: -25, y: 40), control: CGPoint(x: 193, y: 103))
                p.addLine(to: CGPoint(x: -600, y: -126))
                p.closeSubpath()
            }, with: .linearGradient(Gradient(stops: [.init(color: color.opacity(0.78), location: 0), .init(color: color.opacity(0.6), location: 0.3), .init(color: color.opacity(0.46), location: 1)]),
                                     startPoint: CGPoint(x: 168, y: 122), endPoint: CGPoint(x: 254, y: -14)))
        }
    }
}

/// A thin arc of light just inside the rim.
private struct Edge: View, Equatable {
    let color: Color
    var body: some View {
        Canvas { c, size in
            let r = size.width / 2, middle = CGPoint(x: r, y: r), all = Path(CGRect(origin: .zero, size: size))
            c.fill(all, with: .conicGradient(Gradient(stops: [
                .init(color: color.opacity(0), location: 0), .init(color: color.opacity(0.32), location: 40.0 / 360),
                .init(color: color.opacity(0.1), location: 80.0 / 360), .init(color: color.opacity(0), location: 150.0 / 360), .init(color: color.opacity(0), location: 1),
            ]), center: middle))
            c.blendMode = .destinationIn
            c.fill(all, with: .radialGradient(Gradient(stops: [.init(color: .clear, location: 0.94), .init(color: .black, location: 0.968), .init(color: .black, location: 0.982), .init(color: .clear, location: 1)]),
                                              center: middle, startRadius: 0, endRadius: r))
        }
    }
}

struct GlassBase: View {
    let px: CGFloat
    let style: GlassStyle
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { g in
            // Reaches the glass's far corner, as in the web design.
            let w = g.size.width, reach = w * CGFloat(2).squareRoot(), isLight = scheme == .light && !style.staysDark
            let flat = style.background ?? (scheme == .light ? style.lightBackground : nil)
            let middle = flat ?? Color(hex: isLight ? 0xfaf9f3 : 0x111617), outer = flat ?? Color(hex: isLight ? 0xf3f1e8 : 0x030607)
            Circle().fill(
                EllipticalGradient(stops: [.init(color: middle, location: 0), .init(color: outer, location: 0.82)],
                                   center: UnitPoint(x: 0.42, y: 0.32), startRadiusFraction: 0, endRadiusFraction: reach * 0.62 / w)
                    .shadow(isLight ? .inner(color: .black.opacity(0.094), radius: 3 * px, x: 0, y: 3 * px) : .inner(color: .black, radius: 4.5 * px, x: 0, y: 5 * px)))
        }
    }
}

// MARK: Rim

/// The shadows that seat the dial in the faceplate.
private struct Seat: View, Equatable {
    let px: CGFloat
    let isAlert: Bool
    let scheme: ColorScheme
    /// How far the shadows reach past the dial, in design pixels.
    static let reach = 48.0

    var body: some View {
        Canvas { c, size in
            let r = size.width / 2 - Self.reach * px
            func disc(_ color: Color, grow: Double = 0, blur: Double = 0, down: Double = 0) {
                var layer = c
                if blur > 0 { layer.addFilter(.blur(radius: blur * px)) }
                layer.fill(Dial.circle(CGPoint(x: size.width / 2, y: size.height / 2 + down * px), r + grow * px), with: .color(color))
            }
            if scheme == .light {
                disc(Color(hex: 0x282e2a, opacity: 0.45), grow: -8, blur: 9, down: 12)
                disc(.black.opacity(0.19), blur: 2.5, down: 2)
            } else {
                disc(.black.opacity(0.75), grow: -8, blur: 11, down: 14)
                disc(.black.opacity(0.45), blur: 3.5, down: 4)
                disc(Color(hex: 0xc7d2ce, opacity: 0.145), blur: 1, down: 1)
            }
            if isAlert {
                disc(Luce.alarm.opacity(0.4), blur: 11)
                disc(Luce.alarm, grow: 3)
            } else {
                disc(Color(dark: 0x151b1c, light: 0x727c77), grow: 2)
            }
        }
    }
}

/// A ring of metal turned on a lathe: fine grooves all the way round, catching the light unevenly. It turns with the light.
private struct RimMetal: View, Equatable {
    let px, rim: CGFloat
    let scheme: ColorScheme

    private static let dark: [(UInt32, Double)] = [(0x151a1c, 0), (0x656e6e, 0.14), (0x2d3436, 0.29), (0x101619, 0.49), (0x78807f, 0.65), (0x313a3d, 0.8), (0x151a1c, 1)]
    private static let light: [(UInt32, Double)] = [(0x969d9a, 0), (0xf3f5ef, 0.14), (0xa0a7a4, 0.29), (0x5d6765, 0.49), (0xeef0ea, 0.65), (0x929c98, 0.8), (0x969d9a, 1)]
    private static let shine = [ColorScheme.dark: glints(dark, unevenness: 0.16), .light: glints(light, unevenness: 0.05)]

    /// The same broad highlights, broken up into many slightly brighter and darker ones.
    private static func glints(_ metal: [(UInt32, Double)], unevenness: Double) -> Gradient {
        var random = Scatter()
        let count = 144
        return Gradient(stops: (0...count).map { i in
            let at = Double(i) / Double(count), next = max(1, metal.firstIndex { $0.1 >= at } ?? metal.count - 1), (a, from) = metal[next - 1], (b, to) = metal[next]
            let share = (at - from) / (to - from), gain = i % count == 0 ? 1 : 1 + unevenness * Double(random.next())
            func channel(_ shift: UInt32) -> Double { min(1, gain * (Double(a >> shift & 255) * (1 - share) + Double(b >> shift & 255) * share) / 255) }
            return .init(color: Color(.sRGB, red: channel(16), green: channel(8), blue: channel(0)), location: at)
        })
    }

    var body: some View {
        Canvas { c, size in
            let outer = size.width / 2, lens = outer - rim * px, middle = CGPoint(x: outer, y: outer)
            c.fill(Dial.circle(middle, outer), with: .conicGradient(Self.shine[scheme]!, center: middle))
            var random = Scatter(), r = lens
            while r < outer {
                let depth = Double(random.next())
                c.stroke(Dial.circle(middle, r), with: .color((depth > 0 ? Color.white : .black).opacity(abs(depth) * (scheme == .light ? 0.16 : depth > 0 ? 0.13 : 0.34))), lineWidth: 0.36 * px)
                r += 0.36 * px
            }
            // Fades out over the last hair's breadth, where the glass begins.
            c.blendMode = .destinationOut
            c.fill(Dial.circle(middle, lens * 1.004), with: .radialGradient(Gradient(stops: [.init(color: .black, location: 0.986), .init(color: .clear, location: 1)]), center: middle, startRadius: 0, endRadius: lens * 1.004))
        }
    }
}

/// The rim's edges, which are lit from above whichever way the light falls on the metal.
private struct RimBevel: View, Equatable {
    let px, rim: CGFloat
    let scheme: ColorScheme

    var body: some View {
        Canvas { c, size in
            let outer = size.width / 2, lens = outer - rim * px, middle = CGPoint(x: outer, y: outer), dial = Dial.circle(middle, outer), isLight = scheme == .light
            /// The shadow, or the light, that falls inwards from the outer edge.
            func inner(_ color: Color, blur: Double, down: Double) {
                var layer = c
                layer.clip(to: dial)
                layer.addFilter(.blur(radius: blur * px))
                layer.fill(Path { $0.addRect(CGRect(x: -20 * px, y: -20 * px, width: size.width + 40 * px, height: size.height + 40 * px)); $0.addPath(Dial.circle(CGPoint(x: outer, y: outer + down * px), outer)) },
                           with: .color(color), style: FillStyle(eoFill: true))
            }
            inner(Color(dark: 0x06090a, light: 0x656f69), blur: 1, down: -2)
            inner(Color(dark: 0xd2dbd5, light: 0xffffff, opacity: 0.27, lightOpacity: 0.7), blur: 0.5, down: 1)
            c.stroke(Dial.circle(middle, outer - 1.5 * px), with: .color(Color(dark: 0xb3c1bb, light: 0xffffff, opacity: 0.145, lightOpacity: 0.5)), lineWidth: px)
            c.stroke(Dial.circle(middle, outer - 2.5 * px), with: .color(Color(dark: 0x090e0f, light: 0x646e67)), lineWidth: px)
            // The polished lip round the glass faces the other way, so it shines at the bottom.
            c.stroke(Dial.circle(middle, lens + 0.55 * px), with: .linearGradient(
                Gradient(stops: [.init(color: .black.opacity(isLight ? 0.2 : 0.5), location: 0), .init(color: .black.opacity(0), location: 0.45), .init(color: .white.opacity(0), location: 0.6), .init(color: .white.opacity(isLight ? 0.6 : 0.3), location: 1)]),
                startPoint: CGPoint(x: outer, y: rim * px), endPoint: CGPoint(x: outer, y: size.height - rim * px)), lineWidth: 0.7 * px)
        }
    }
}

/// Always the same row of numbers.
private struct Scatter {
    private var state: UInt32 = 2016
    /// Between -1 and 1.
    mutating func next() -> Float {
        state = state &* 1_664_525 &+ 1_013_904_223
        return Float(state >> 8) / Float(1 << 23) - 1
    }
    /// Between 0 and 1.
    mutating func share() -> Float { (next() + 1) / 2 }
}
