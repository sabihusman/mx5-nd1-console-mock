import SwiftUI

/// The right half of Drive School: the mode knob, the last three downshifts and a tip.
struct SchoolPanel: View {
    let feed: DialFeed
    @Environment(\.isOnSoulRed) private var isOnSoulRed
    @Environment(\.designPixel) private var px   // already includes the design's 1.035 enlargement

    static let origin = CGPoint(x: 402.59, y: 20.36)

    var body: some View {
        ZStack(alignment: .topLeading) {
            ModeSelector(feed: feed)
            Downshifts(shifts: Array(feed.shown.downshifts.prefix(3)), isOnSoulRed: isOnSoulRed)
                .frame(width: 397.25 * px, height: 166 * px)
                .offset(y: 92 * px)
                .allowsHitTesting(false) // swipes here change window
            (Text(tipTitle).foregroundStyle(Color(dark: 0xb5c0a7, light: 0x525b54)) + Text(" · " + feed.shown.mode.tip))
                .font(.custom("Helvetica Neue", fixedSize: 12 * px))
                .lineSpacing(3 * px)
                .foregroundStyle(Color(dark: 0xb4c2a9, light: 0x525b54))
                .frame(width: 397.25 * px, alignment: .leading)
                .offset(y: 265.6 * px)
                .allowsHitTesting(false)
        }
    }

    private var tipTitle: String { feed.shown.mode == .perf ? "Performance" : feed.shown.mode.rawValue.capitalized }
}

private struct Downshifts: View, Equatable {
    let shifts: [Downshift]
    let isOnSoulRed: Bool
    /// Column text edges, in design pixels.
    private static let columns = (shift: 12.0, error: 98.2, event: 223.0, grade: 385.2)

    var body: some View {
        Canvas { c, size in
            c.scaleBy(x: size.width / 397.25, y: size.width / 397.25)
            let columns = Self.columns
            for (title, x, align) in [("SHIFT", columns.shift, GraphicsContext.Align.leading), ("BLIP ERROR", columns.error, .leading), ("EVENT", columns.event, .leading), ("GRADE", columns.grade, .trailing)] {
                c.label(title, x: x, y: 15.5, .plain(10), color: isOnSoulRed ? Luce.onSoulRed : Color(dark: 0x9aa39b, light: 0x525b54), tracking: 1.4, align: align)
            }
            if shifts.isEmpty { c.label("Your next downshift will show here.", x: columns.shift, y: 50, .plain(13), color: Color(dark: 0x9aa39b, light: 0x525b54), align: .leading) }
            for (i, shift) in shifts.enumerated() {
                let row = CGRect(x: 0, y: 24 + Double(i) * 48, width: 397.25, height: 42), color = shift.isMatched ? Color(dark: 0x7fc79c, light: 0x286044) : Color(dark: 0xe3a868, light: 0x805411)
                c.fill(Path(roundedRect: row, cornerRadius: 9, style: .circular), with: .color(Color(dark: 0x0d1112, light: 0xe9ebe3)))
                var edges = c
                edges.clip(to: Path(roundedRect: row, cornerRadius: 9, style: .circular))
                edges.stroke(Dial.line(4, row.minY + 0.5, row.maxX - 4, row.minY + 0.5), with: .color(Color(dark: 0, light: 0xa2aaa4)), lineWidth: 1)
                edges.stroke(Dial.line(4, row.maxY - 0.5, row.maxX - 4, row.maxY - 0.5), with: .color(Color(dark: 0xffffff, light: 0xffffff, opacity: 0.09, lightOpacity: 1)), lineWidth: 1)
                func baseline(_ size: Double) -> Double { row.midY + 0.37 * size }
                c.label("\(shift.from) → \(shift.to)", x: columns.shift, y: baseline(16), .plain(16), color: Color(dark: 0xe6eadf, light: 0x18181a), align: .leading)
                let width = c.label(shift.signedDelta + " ", x: columns.error, y: baseline(15), .plain(15), color: color, align: .leading)
                c.label("RPM", x: columns.error + width, y: baseline(15), .plain(10), color: color.opacity(0.7), tracking: 0.5, align: .leading)
                c.label(shift.verdict, x: columns.event, y: baseline(12), .plain(12), color: Color(dark: 0xa9b1aa, light: 0x525b54), tracking: 0.3, align: .leading)
                c.label(String(shift.score), x: columns.grade, y: baseline(20), .plain(20), color: Color(dark: 0xfee678, light: 0x805411), align: .trailing)
            }
        }
        .accessibilityRepresentation {
            VStack { ForEach(Array(shifts.enumerated()), id: \.offset) { Text("Downshift \($1.from) to \($1.to), \($1.verdict), \($1.signedDelta) RPM, grade \($1.score)") } }
        }
    }
}

private struct ModeSelector: View {
    let feed: DialFeed
    @Environment(\.designPixel) private var px
    @Environment(\.isOnSoulRed) private var isOnSoulRed

    var body: some View {
        let model = feed.model, mode = feed.shown.mode, lit = model.knobHasLanded
        ZStack(alignment: .topLeading) {
            ForEach(DriveMode.allCases, id: \.self) { m in
                let spot: (x: Double, y: Double) = [.eco: (63.18, 7), .city: (117, -7), .perf: (170.82, 7)][m]!
                Button { model.select(m) } label: {
                    ModeName(title: m == .perf ? "PERF" : m.title, color: m == mode && lit ? (isOnSoulRed ? m.letteringOnSoulRed : m.lettering) : isOnSoulRed ? Luce.onSoulRed : Color(dark: 0x858e87, light: 0x606562), selected: m == mode, glows: m == mode && lit)
                        .animation(.linear(duration: 0.14), value: lit)
                        .frame(width: 54 * px, height: 34 * px)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m == .perf ? "Performance" : m.rawValue.capitalized)
                .accessibilityAddTraits(m == mode ? .isSelected : [])
                .offset(x: (spot.x - 27) * px, y: spot.y * px)
            }
            ModeKnob(angle: model.knobAngle, lit: lit ? mode : nil).equatable()
                .frame(width: 62 * px, height: 62 * px)
                .contentShape(.circle)
                .onTapGesture { model.select(mode.next) }
                .gesture(DragGesture(minimumDistance: 12).onEnded { drag in
                    let dx = drag.translation.width / px, dy = drag.translation.height / px
                    if abs(dx) >= 20, abs(dx) > abs(dy) * 1.2 { model.select(mode.moved(by: dx > 0 ? 1 : -1)) }
                })
                .accessibilityElement()
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel("Driving mode")
                .accessibilityValue(mode.title.capitalized)
                .offset(x: (117 - 31) * px, y: 25 * px)
        }
    }
}

private extension DriveMode {
    var color: Color {
        switch self {
        case .eco: Luce.Lamp.clutch
        case .city: Luce.Lamp.yellow
        case .perf: Luce.Lamp.coral
        }
    }
    var lettering: Color {
        switch self {
        case .eco: Luce.clutch
        case .city: Color(dark: 0xfee678, light: 0x805411)
        case .perf: Luce.coral
        }
    }
    var letteringOnSoulRed: Color {
        switch self {
        case .eco: Color(hex: 0xb9f5d3)
        case .city: Color(hex: 0xfee678)
        case .perf: Color(hex: 0xffffff)
        }
    }
}

private struct ModeName: View {
    let title: String
    let color: Color
    let selected, glows: Bool
    @Environment(\.designPixel) private var px
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        Text(title)
            .font(.custom(selected ? "HelveticaNeue-Medium" : "Helvetica Neue", fixedSize: 11 * px))
            .tracking(1.5 * px)
            .foregroundStyle(color)
            .shadow(color: glows && scheme == .dark ? color : .clear, radius: 4 * px)
    }
}

private struct ModeKnob: View, Equatable {
    let angle: Double
    let lit: DriveMode?

    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 60
            ZStack {
                Well()
                ForEach(DriveMode.allCases, id: \.self) { mode in
                    let on = mode == lit
                    Tick().stroke(on ? mode.color : Color(hex: 0x5d6663), style: StrokeStyle(lineWidth: 1.5 * k, lineCap: .round))
                        .shadow(color: on ? mode.color : .clear, radius: 1.4 * k)
                        .rotationEffect(.degrees(KnobTurn.angle(for: mode)))
                }
                Disc()
                .rotationEffect(.degrees(angle))
                .shadow(color: .black.opacity(0.75), radius: 1.7 * k, y: 2.4 * k)
                Pointer()
                .rotationEffect(.degrees(angle))
                .shadow(color: .black.opacity(0.6), radius: 0.8 * k, x: 0.8 * k, y: 1.4 * k)
                Shine()
            }
        }
    }

    private struct Tick: Shape {
        func path(in rect: CGRect) -> Path {
            let k = rect.width / 60
            return Dial.line(30 * k, 3.2 * k, 30 * k, 6.2 * k)
        }
    }

    private struct Well: View {
        var body: some View {
            KnobCanvas { c in
                let ring = Dial.circle(CGPoint(x: 30, y: 30), 28.6)
                c.fill(ring, with: .radialGradient(Gradient(stops: [.init(color: Color(hex: 0x070b0c), location: 0.7), .init(color: Color(hex: 0x1c2526), location: 1)]), center: CGPoint(x: 30, y: 27.14), startRadius: 0, endRadius: 31.46))
                c.stroke(ring, with: .linearGradient(Gradient(stops: [.init(color: Color(hex: 0x9aa6a1), location: 0), .init(color: Color(hex: 0x2b3535), location: 0.35), .init(color: Color(hex: 0x101819), location: 0.7), .init(color: Color(hex: 0x5f6e69), location: 1)]),
                                                     startPoint: CGPoint(x: 10, y: 1.4), endPoint: CGPoint(x: 50, y: 58.6)), lineWidth: 1.6)
            }
        }
    }

    private struct Shine: View {
        var body: some View {
            KnobCanvas { c in
                let middle = CGPoint(x: 30, y: 30), light = CGPoint(x: 23.95, y: 18.77)
                c.fill(Dial.circle(middle, 21.6), with: .radialGradient(Gradient(stops: [.init(color: .white.opacity(0.4), location: 0), .init(color: .white.opacity(0), location: 0.45)]), center: light, startRadius: 0, endRadius: 34.56))
                c.fill(Dial.circle(middle, 21.6), with: .radialGradient(Gradient(stops: [.init(color: .black.opacity(0), location: 0.62), .init(color: .black.opacity(0.5), location: 1)]), center: light, startRadius: 0, endRadius: 34.56))
                c.stroke(Dial.circle(middle, 17.6), with: .linearGradient(Gradient(colors: [Color(hex: 0xffb5a6), Color(hex: 0xb3463b, opacity: 0.3), Color(hex: 0x2a0c0b)]), startPoint: CGPoint(x: 19.4, y: 15.9), endPoint: CGPoint(x: 40.6, y: 44.1)), lineWidth: 0.7)
            }
        }
    }

    // Drawn once each; only turned after that.
    private struct Disc: View {
        var body: some View {
            KnobCanvas { c in
                let middle = CGPoint(x: 30, y: 30)
                c.fill(Dial.circle(middle, 21.6), with: .color(Color(hex: 0x4a1614)))
                c.stroke(Dial.circle(middle, 20.3), with: .color(Color(hex: 0x1d0807)), style: StrokeStyle(lineWidth: 2.6, dash: [1, 1.126]))
                c.fill(Dial.circle(middle, 17.6), with: .color(Color(hex: 0xa9362e)))
            }
        }
    }

    private struct Pointer: View {
        var body: some View {
            KnobCanvas { c in
                for (side, color) in [(-1.0, Color(hex: 0xd86a5c)), (1, Color(hex: 0x8c2a25))] {
                    c.fill(Path { p in
                        p.move(to: CGPoint(x: 30, y: 34.5))
                        p.addLine(to: CGPoint(x: 30 + side * 5.8, y: 33.2))
                        p.addLine(to: CGPoint(x: 30 + side * 2.6, y: 11.6))
                        p.addQuadCurve(to: CGPoint(x: 30, y: 9), control: CGPoint(x: 30 + side * 1.8, y: 9))
                        p.closeSubpath()
                    }, with: .color(color))
                }
                c.stroke(Dial.line(30, 12.2, 30, 19), with: .color(Color(hex: 0xf6e9df)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }
        }
    }

    /// A 60 × 60 space. The drawing reaches past it slightly, as in the web design.
    private struct KnobCanvas: View {
        let draw: (inout GraphicsContext) -> Void
        var body: some View {
            Canvas { c, size in
                c.scaleBy(x: size.width / 60, y: size.width / 60)
                draw(&c)
            }
        }
    }
}
