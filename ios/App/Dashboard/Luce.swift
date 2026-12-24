import SwiftUI

/// The design's colours. Named as in the web dashboard.
enum Luce {
    static let ink = Color(hex: 0xcacaca)
    static let muted = Color(hex: 0x999999)
    static let yellow = Color(hex: 0xfee678)
    static let orange = Color(hex: 0xfc9f51)
    static let green = Color(hex: 0x449469)
    static let clutch = Color(hex: 0x60b788)
    static let red = Color(hex: 0xb72824)

    /// Large readings use the Rounded face; the G-force dial uses Helvetica Neue.
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: size, weight: weight, design: .rounded) }
    static func plain(_ size: CGFloat) -> Font { .custom("Helvetica Neue", fixedSize: size) }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: opacity)
    }
}

extension EnvironmentValues {
    /// Screen points per design pixel, so everything is drawn at full sharpness on every phone size.
    @Entry var designPixel: CGFloat = 1
}

/// Every dial is drawn in a 300 × 300 space centred on 150, 150, whatever its size on screen.
struct DialCanvas: View {
    let draw: (inout GraphicsContext) -> Void
    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 300, y: size.width / 300)
            draw(&context)
        }
    }
}

enum Dial {
    static let centre = CGPoint(x: 150, y: 150)

    /// Angles are in degrees clockwise from straight up.
    static func point(_ radius: Double, _ angle: Double) -> CGPoint {
        CGPoint(x: 150 + radius * sin(angle * .pi / 180), y: 150 - radius * cos(angle * .pi / 180))
    }
    static func arc(_ radius: Double, _ from: Double, _ to: Double) -> Path {
        Path { $0.addArc(center: centre, radius: radius, startAngle: .degrees(from - 90), endAngle: .degrees(to - 90), clockwise: to < from) }
    }
    static func tick(_ angle: Double, _ from: Double, _ to: Double) -> Path {
        Path { $0.move(to: point(from, angle)); $0.addLine(to: point(to, angle)) }
    }
}

extension GraphicsContext {
    /// Centred text placed by its baseline.
    func label(_ string: String, x: Double, y: Double, font: Font, color: Color, tracking: Double = 0) {
        let text = resolve(Text(string).font(font).tracking(tracking).foregroundStyle(color))
        let room = CGSize(width: 1000, height: 1000)
        // Spacing is also added after the last letter; leave it out of the centring.
        draw(text, at: CGPoint(x: x + max(0, tracking) / 2, y: y - text.firstBaseline(in: text.measure(in: room))), anchor: .top)
    }

    struct Scale {
        var max: Double, step: Double, major: Double
        var start = -136.0, end = 136.0, radius = 130.0, labelRadius = 109.0, font = 18.0
        var color: Color
        /// Values from here up belong to the red zone.
        var redFrom = Double.infinity
    }

    /// Ticks and numbers. `red` picks which part to draw, so the rest can change colour on its own.
    func scale(_ s: Scale, red: Bool) {
        for i in 0...Int((s.max / s.step).rounded()) {
            let v = Double(i) * s.step
            guard (v >= s.redFrom - 1e-9) == red else { continue }
            func on(_ unit: Double) -> Bool { abs(v / unit - (v / unit).rounded()) < 0.001 }
            let angle = s.start + v / s.max * (s.end - s.start), big = on(s.major)
            let color = red ? Luce.red : s.color
            stroke(Dial.tick(angle, s.radius - (big ? 11 : on(s.major / 2) ? 7 : 4), s.radius), with: .color(color), lineWidth: big ? 1.8 : 0.7)
            if big {
                let p = Dial.point(s.labelRadius, angle)
                label(WebMath.whole(v), x: p.x, y: p.y + s.font * 0.34, font: Luce.rounded(s.font), color: color, tracking: -0.5)
            }
        }
    }

    /// A window cut into the dial face: dark recess, shadow under the upper edge, light lower lip.
    func window(y: Double, width: Double, height: Double, corner: Double) {
        let rect = CGRect(x: 150 - width / 2, y: y, width: width, height: height)
        let shape = Path(roundedRect: rect, cornerRadius: corner, style: .circular)
        let top = CGPoint(x: 150, y: rect.minY), bottom = CGPoint(x: 150, y: rect.maxY)
        fill(shape, with: .color(Color(hex: 0x040607)))
        fill(shape, with: .linearGradient(Gradient(stops: [.init(color: .black.opacity(0.85), location: 0), .init(color: .black.opacity(0), location: 0.32)]), startPoint: top, endPoint: bottom))
        stroke(shape, with: .linearGradient(Gradient(colors: [.black, Color(hex: 0x11171a), Color(hex: 0x7d8884)]), startPoint: top, endPoint: bottom), lineWidth: 1.3)
    }
}

/// The width of a reading's window: its widest number plus a margin on each side.
enum ReadingWindow {
    static let tachWidth = width(size: 64, digits: 4)
    static let speedWidth = width(size: 83.2, digits: 3)

    private static func width(size: CGFloat, digits: CGFloat) -> Double {
        let system = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .light)
        let font = system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
        let digit = ("0" as NSString).size(withAttributes: [.font: font]).width
        return digit * digits + 18
    }
}
