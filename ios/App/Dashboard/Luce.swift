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
    static let blue = Color(hex: 0x2c4999)
    static let dim = Color(hex: 0x414141)
    static let dark = Color(hex: 0x080808)
    static let ice = Color(hex: 0x95c9dd)
    static let coral = Color(hex: 0xe78a7e)
    static let alarm = Color(hex: 0xe7584f)
}

/// Speed, RPM and every reading in a window use the Rounded face; the rest use Helvetica Neue.
struct Lettering {
    let font: Font
    var isRounded = false

    static func rounded(_ size: CGFloat) -> Lettering { .init(font: .system(size: size, design: .rounded), isRounded: true) }
    static func reading(_ size: CGFloat) -> Lettering { .init(font: .system(size: size, weight: .light, design: .rounded).monospacedDigit(), isRounded: true) }
    static func plain(_ size: CGFloat) -> Lettering { .init(font: .custom("Helvetica Neue", fixedSize: size)) }
    static func medium(_ size: CGFloat) -> Lettering { .init(font: .custom("HelveticaNeue-Medium", fixedSize: size)) }
    static func condensed(_ size: CGFloat) -> Lettering { .init(font: .custom("HelveticaNeue-CondensedBold", fixedSize: size)) }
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
    static func circle(_ p: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)) }
    static func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Path { Path { $0.move(to: CGPoint(x: x1, y: y1)); $0.addLine(to: CGPoint(x: x2, y: y2)) } }
    static func tick(_ angle: Double, _ from: Double, _ to: Double) -> Path {
        Path { $0.move(to: point(from, angle)); $0.addLine(to: point(to, angle)) }
    }
}

extension GraphicsContext {
    enum Align { case leading, centre, trailing }

    /// Text placed by its baseline. Returns its width.
    @discardableResult
    func label(_ string: String, x: Double, y: Double, _ lettering: Lettering, color: Color, tracking: Double = 0, align: Align = .centre) -> Double {
        let text = resolve(Text(string).font(lettering.font).tracking(tracking).foregroundStyle(color))
        let size = text.measure(in: CGSize(width: 1000, height: 1000))
        // Spacing is also added after the last letter; the web leaves it out when centring the Rounded face.
        let trim = lettering.isRounded ? max(0, tracking) / 2 : 0
        let left = switch align { case .leading: x; case .centre: x + trim - size.width / 2; case .trailing: x - size.width }
        draw(text, at: CGPoint(x: left, y: y - text.firstBaseline(in: size)), anchor: .topLeading)
        return size.width
    }

    struct Scale {
        var max: Double, step: Double, major: Double
        var start = -136.0, end = 136.0, radius = 130.0, labelRadius = 109.0, font = 18.0
        var color: Color
        var lettering: (CGFloat) -> Lettering = { .rounded($0) }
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
                label(WebMath.whole(v), x: p.x, y: p.y + s.font * 0.34, s.lettering(s.font), color: color, tracking: -0.5)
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

extension GraphicsContext {
    /// A reading in its own window, with the unit after the digits.
    func reading(_ value: String, unit: String, baseline y: Double, size: Double, color: Color = Luce.ink, height: Double, corner: Double = 12) {
        window(y: y - size * 0.36 - height / 2, width: ReadingWindow.width(size: size, digits: 3, unit: unit), height: height, corner: corner)
        let digits = ReadingWindow.width(value, size: size, tracking: -1), gap = size * 0.07, small = size * 0.46
        let left = 150 - (digits + gap + ReadingWindow.width(unit, size: small, tracking: 0)) / 2
        label(value, x: left, y: y, .reading(size), color: color, tracking: -1, align: .leading)
        label(unit, x: left + digits + gap, y: y, .reading(small), color: color.opacity(0.72), align: .leading)
    }
}

/// The width of a reading's window: its widest number plus a margin on each side.
@MainActor
enum ReadingWindow {
    static let tachWidth = width(size: 64, digits: 4)
    static let speedWidth = width(size: 83.2, digits: 3)

    nonisolated static func width(size: Double, digits: Int, unit: String = "") -> Double {
        let unitWidth = unit.isEmpty ? 0 : width(unit, size: size * 0.46, tracking: 0) + size * 0.07
        return width("0", size: size, tracking: 0) * Double(digits) + unitWidth + 18
    }

    nonisolated static func width(_ text: String, size: Double, tracking: Double) -> Double {
        let system = UIFont.monospacedDigitSystemFont(ofSize: size, weight: .light)
        let font = system.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? system
        return (text as NSString).size(withAttributes: [.font: font]).width + tracking * Double(text.count)
    }
}
