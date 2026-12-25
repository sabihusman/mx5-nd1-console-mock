import SwiftUI

/// The round buttons in the corners: a metal rim, a dark recess, and an accent along the lower edge.
struct CornerFace: View, Equatable {
    static let size = 51.52
    /// Tells one picture from another: a face is drawn again only when this changes.
    let name: String
    let accent: Color
    /// Draws the picture in a 168 × 168 space.
    let picture: (inout GraphicsContext) -> Void
    @Environment(\.designPixel) private var px
    @Environment(\.colorScheme) private var scheme

    nonisolated static func == (a: Self, b: Self) -> Bool { a.name == b.name }

    var body: some View {
        ZStack {
            if scheme == .light {
                Circle().fill(.black.opacity(0.19)).blur(radius: 3 * px).offset(y: 3 * px)
                Circle().fill(.white.opacity(0.7)).offset(y: px)
            } else {
                Circle().fill(.black.opacity(0.6)).blur(radius: 5 * px).offset(y: 4 * px)
                Circle().fill(Color(hex: 0xb6c8be, opacity: 0.267)).offset(y: px)
            }
            Circle().fill(LinearGradient(stops: [.init(color: Color(dark: 0x87938f, light: 0xfcfdf7), location: 0), .init(color: Color(dark: 0x273131, light: 0x9ba5a0), location: 0.35), .init(color: Color(dark: 0x111a1b, light: 0x5e6963), location: 0.7), .init(color: Color(dark: 0x566560, light: 0xe3e7df), location: 1)],
                                         startPoint: UnitPoint(x: 0.1, y: -0.07), endPoint: UnitPoint(x: 0.9, y: 1.07)))
            Circle().inset(by: 1.84 * px).fill(
                EllipticalGradient(stops: [.init(color: Color(dark: 0x25312e, light: 0xfafbf4), location: 0), .init(color: Color(dark: 0x0b1213, light: 0xe3e7df), location: 0.78)], center: UnitPoint(x: 0.45, y: 0.2), startRadiusFraction: 0, endRadiusFraction: 0.95)
                    .shadow(scheme == .light ? .inner(color: .black.opacity(0.19), radius: 1.5 * px, x: 0, y: px) : .inner(color: .black.opacity(0.867), radius: 2.5 * px, x: 0, y: 2 * px)))
            Canvas { c, size in
                c.scaleBy(x: size.width / 168, y: size.height / 168)
                picture(&c)
            }
            .padding(1.84 * px)
            LowerEdge().fill(accent, style: FillStyle(eoFill: true)).padding(2.76 * px)
        }
        .frame(width: Self.size * px, height: Self.size * px)
    }

    /// Thickest at the bottom, thinning out to nothing at the sides.
    private struct LowerEdge: Shape {
        func path(in rect: CGRect) -> Path {
            let r = rect.width / 2, thick = rect.width * 0.04
            return Path { p in
                p.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: r, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
                p.closeSubpath()
                p.addPath(Path { q in
                    q.addArc(center: .zero, radius: r, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
                    q.closeSubpath()
                }.applying(CGAffineTransform(translationX: rect.midX, y: rect.midY).scaledBy(x: 1, y: (r - thick) / r)))
            }
        }
    }
}

struct CornerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.contentShape(.capsule).brightness(configuration.isPressed ? 0.05 : 0)
    }
}

/// Goes to the window before or after this one, and shows that window's picture.
struct WindowButton: View {
    let destination: ConsoleWindow
    let isNext: Bool
    let action: () -> Void
    @Environment(\.designPixel) private var px
    @Environment(\.isOnSoulRed) private var isOnSoulRed
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isNext ? .trailing : .leading) {
                CornerFace(name: destination.name, accent: destination.accent, picture: destination.picture).equatable()
                Arrow(isNext: isNext, px: px).equatable().environment(\.colorScheme, isOnSoulRed ? .dark : scheme)
            }
            .frame(width: 73.6 * px, height: CornerFace.size * px)
        }
        .buttonStyle(CornerButtonStyle())
        .accessibilityLabel("\(isNext ? "Next" : "Previous") window: \(destination.name)")
        .accessibilityShowsLargeContentViewer { Label(destination.name, systemImage: isNext ? "chevron.right" : "chevron.left") }
    }

    private struct Arrow: View, Equatable {
        let isNext: Bool
        let px: CGFloat
        var body: some View {
            Canvas { c, size in
                c.scaleBy(x: px, y: px)
                c.label(isNext ? "›" : "‹", x: isNext ? 10.6 : 63, y: 43.6, Lettering(font: .custom("Arial", fixedSize: 13.8)), color: Color(dark: 0xd6d6d6, light: 0x242b26))
            }
        }
    }
}

/// Where the sun is around the car.
struct SunCompass: View, Equatable {
    struct Reading: Equatable {
        var north = -70.0                       // degrees
        var sun = CGPoint(x: 6.6, y: -5)       // from the centre, in the drawing's units
        var hasSet = false

        init() {}
        init(_ light: SunLight) {
            // The dot sits at the sun's bearing, nearer the centre when the sun is higher.
            let r = 16.5 * (1 - max(light.elevation, 0) / 90), bearing = light.bearing * .pi / 180
            sun = CGPoint(x: WebMath.round(r * sin(bearing) * 20) / 20, y: WebMath.round(-r * cos(bearing) * 20) / 20)
            north = WebMath.round(-light.heading * 5) / 5
            hasSet = light.elevation < -5
        }

        /// Half a degree moves the compass's edge by less than a pixel.
        func looksLike(_ other: Reading) -> Bool { hasSet == other.hasSet && sun == other.sun && abs(north - other.north) < 0.5 }

        var spoken: String {
            if hasSet { return "The sun has set" }
            let quarter = Int((atan2(sun.x, -sun.y) / (.pi / 2)).rounded())
            return "Sun " + ["behind", "to the left", "ahead", "to the right", "behind"][quarter + 2]
        }
    }
    let reading: Reading

    var body: some View {
        let reading = reading
        CornerFace(name: "\(reading)", accent: Luce.Lamp.orange) { c in
            // Drawn in a 50 × 50 space centred on zero.
            c.translateBy(x: 84, y: 84)
            c.scaleBy(x: 168 / 50, y: 168 / 50)
            c.stroke(Dial.circle(.zero, 10.5), with: .color(Color(dark: 0x6d7774, light: 0x5c655f, opacity: 1.0 / 3, lightOpacity: 0.4)), style: StrokeStyle(lineWidth: 0.6, dash: [1.5, 2.5]))
            var ring = c
            ring.rotate(by: .degrees(reading.north))
            for line in [Dial.line(21.5, 0, 17.5, 0), Dial.line(0, 21.5, 0, 17.5), Dial.line(-21.5, 0, -17.5, 0)] { ring.stroke(line, with: .color(Color(dark: 0x8d9794, light: 0x5c655f)), lineWidth: 1) }
            ring.stroke(Dial.line(0, -21.5, 0, -16.5), with: .color(Luce.alarm), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            ring.label("N", x: 0, y: -9.6, Lettering(font: .system(size: 7.6, weight: .bold)), color: Luce.alarm)
            c.fill(Path { $0.addLines([CGPoint(x: 0, y: -7), CGPoint(x: 4.6, y: 6.5), CGPoint(x: 0, y: 3.8), CGPoint(x: -4.6, y: 6.5)]); $0.closeSubpath() }, with: .color(Color(dark: 0xcacaca, light: 0x242b26)))
            if reading.hasSet { c.opacity = 0.15 }
            c.fill(Dial.circle(reading.sun, 3.4), with: .color(Luce.Lamp.yellow))
            c.stroke(Dial.circle(reading.sun, 3.4), with: .color(Luce.Lamp.orange), lineWidth: 1.1)
        }
        .accessibilityElement()
        .accessibilityLabel("Sun compass")
        .accessibilityValue(reading.spoken)
    }
}

/// Opens the settings.
struct SettingsButton: View {
    let action: () -> Void
    var body: some View {
        Button(action: action) { face }
            .buttonStyle(CornerButtonStyle())
            .accessibilityLabel("Settings")
            .accessibilityShowsLargeContentViewer { Label("Settings", systemImage: "slider.horizontal.3") }
    }
    private var face: some View {
        CornerFace(name: "settings", accent: Luce.Lamp.ice) { c in
            for y in [60.0, 84, 108] { c.stroke(Dial.line(46, y, 122, y), with: .color(.pale), style: StrokeStyle(lineWidth: 3, lineCap: .round)) }
            for p in [CGPoint(x: 68, y: 60), CGPoint(x: 76, y: 108)] {
                c.fill(Dial.circle(p, 9), with: .color(Color(dark: 0x0b1213, light: 0xeef0e8)))
                c.stroke(Dial.circle(p, 9), with: .color(.pale), lineWidth: 3)
            }
            c.fill(Dial.circle(CGPoint(x: 102, y: 84), 10), with: .color(Luce.Lamp.ice))
        }
    }
}

private extension Color {
    static let pale = Color(dark: 0xededed, light: 0x242b26)
    static let signalRed = Color(hex: 0xe8251e)
    static let signalYellow = Color(hex: 0xf5c400)
    static let signalGreen = Color(hex: 0x34c26b)
    static let signalOrange = Color(hex: 0xff7a1a)
}

extension ConsoleWindow {
    var accent: Color {
        switch self {
        case .drive: Luce.Lamp.coral
        case .engine: Luce.Lamp.yellow
        case .session: Luce.Lamp.orange
        case .dynamics: Luce.Lamp.ice
        case .school: Luce.Lamp.clutch
        }
    }

    func picture(_ c: inout GraphicsContext) {
        func pen(_ width: Double) -> StrokeStyle { StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round) }
        func arc(_ x: Double, _ y: Double, _ r: Double, _ from: Double, _ to: Double) -> Path {
            Path { $0.addArc(center: CGPoint(x: x, y: y), radius: r, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false) }
        }
        func dot(_ x: Double, _ y: Double, _ r: Double) -> Path { Dial.circle(CGPoint(x: x, y: y), r) }
        func shape(_ points: [(Double, Double)]) -> Path { Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }); $0.closeSubpath() } }
        switch self {
        case .drive:
            c.stroke(dot(84, 84, 44), with: .color(.pale), lineWidth: 3)
            c.fill(dot(84, 84, 11), with: .color(.signalRed))
            for line in [Dial.line(74, 84, 40, 84), Dial.line(94, 84, 128, 84), Dial.line(84, 94, 84, 128)] { c.stroke(line, with: .color(.pale), style: pen(3)) }
            c.stroke(Dial.line(84, 37, 84, 50), with: .color(.signalRed), style: pen(6))
        case .engine:
            c.stroke(arc(84, 84, 52, 135, 405), with: .color(Color(hex: 0x5e5e5e)), style: pen(2))
            c.stroke(arc(84, 84, 52, 135, 302.4), with: .color(.signalYellow), style: pen(6))
            c.stroke(arc(84, 84, 52, 15, 45), with: .color(.signalGreen), style: pen(6))
            c.stroke(shape([(72, 66), (96, 66), (96, 74), (108, 74), (108, 82), (114, 82), (114, 98), (108, 98), (108, 106), (66, 106), (60, 98), (52, 98), (52, 84), (60, 84), (60, 74), (72, 74)]), with: .color(.pale), style: pen(3))
            for line in [Dial.line(84, 60, 84, 66), Dial.line(77, 60, 91, 60)] { c.stroke(line, with: .color(.pale), style: pen(3)) }
            c.fill(shape([(88, 78), (77, 92), (85, 92), (80, 102), (92, 87), (84, 87)]), with: .color(.signalYellow))
        case .session:
            c.fill(Path(roundedRect: CGRect(x: 77, y: 34, width: 14, height: 6), cornerRadius: 2), with: .color(.pale))
            c.stroke(Dial.line(84, 40, 84, 48), with: .color(.pale), style: pen(3))
            c.stroke(Dial.line(112.3, 61.7, 117.6, 56.4), with: .color(.pale), style: pen(4))
            c.stroke(dot(84, 90, 40), with: .color(.pale), lineWidth: 3)
            var slice = arc(84, 90, 40, -90, -30)
            c.stroke(slice, with: .color(.signalOrange), style: pen(5))
            slice.addLine(to: CGPoint(x: 84, y: 90))
            slice.closeSubpath()
            c.fill(slice, with: .color(.signalOrange.opacity(0.28)))
            c.stroke(Dial.line(84, 90, 106, 77.3), with: .color(.pale), style: pen(3))
            c.fill(dot(84, 90, 4.5), with: .color(.signalOrange))
        case .dynamics:
            c.stroke(dot(84, 84, 52), with: .color(.pale), lineWidth: 3)
            for r in [34.0, 17] { c.stroke(dot(84, 84, r), with: .color(Color(hex: 0x4a4a4a)), lineWidth: 1.5) }
            for line in [Dial.line(32, 84, 136, 84), Dial.line(84, 32, 84, 136)] { c.stroke(line, with: .color(Color(hex: 0x5e5e5e)), style: pen(1.5)) }
            c.stroke(Path { $0.move(to: CGPoint(x: 84, y: 84)); $0.addCurve(to: CGPoint(x: 108, y: 62), control1: CGPoint(x: 92, y: 82), control2: CGPoint(x: 100, y: 76)) }, with: .color(.pale.opacity(0.55)), style: pen(2.5))
            c.fill(dot(108, 62, 16), with: .color(.signalYellow.opacity(0.22)))
            c.fill(dot(108, 62, 7), with: .color(.signalYellow))
        case .school:
            for (x, y, r) in [(42.0, 42.0, 50.0), (72, 72, 26)] {
                c.stroke(Path { p in
                    p.move(to: CGPoint(x: x, y: 134))
                    p.addLine(to: CGPoint(x: x, y: y + r))
                    p.addQuadCurve(to: CGPoint(x: x + r, y: y), control: CGPoint(x: x, y: y))
                    p.addLine(to: CGPoint(x: 134, y: y))
                }, with: .color(Color(hex: 0x5e5e5e)), style: pen(2))
            }
            c.stroke(Path { p in
                p.move(to: CGPoint(x: 50, y: 134))
                p.addCurve(to: CGPoint(x: 80, y: 80), control1: CGPoint(x: 50, y: 104), control2: CGPoint(x: 64, y: 84))
                p.addCurve(to: CGPoint(x: 130, y: 48), control1: CGPoint(x: 98, y: 76), control2: CGPoint(x: 116, y: 62))
            }, with: .color(.pale), style: pen(3))
            c.fill(dot(50, 112, 5.5), with: .color(.signalRed))
            c.fill(dot(80, 80, 7), with: .color(.signalYellow))
            c.fill(dot(122, 55, 5.5), with: .color(.signalGreen))
        }
    }
}
