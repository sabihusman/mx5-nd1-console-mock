import SwiftUI

struct TachDial: View {
    let feed: DialFeed

    var body: some View {
        let shown = feed.shown, cue = shown.shiftCue == .shift, text = feed.text
        ZStack {
            TachFace()
            CueFade(cue: cue) { TachScale(color: $0 ? Luce.cue : Luce.yellow, line: $0 ? Luce.cue : Luce.Line.yellow) }
            CueFade(cue: cue) { green in
                Reading(text: text.rpm, size: 64, baseline: 173, color: green ? Luce.cue : Luce.ink)
            }
            Reading(text: shown.gear, size: 36, baseline: 229, color: shown.clutch == true ? Luce.clutch : Luce.yellow, isMain: false)
            Reading(text: shown.gearCaption, size: 11, baseline: 257, color: Luce.muted, tracking: 1.4, isMain: false)
            if let target = shown.blipTarget { TargetMark(angle: -136 + Double(target) / 8000 * 272) }
            HubShadow()
            TachNeedle(feed: feed, color: cue || shown.clutch == true ? Luce.clutch : TachNeedle.resting)
            NeedleHub(light: feed.light)
        }
        .accessibilityElement()
        .accessibilityLabel("Engine speed")
        .accessibilityValue("\(text.rpm) RPM, gear \(shown.gear)")
    }
}

struct SpeedDial: View {
    let feed: DialFeed

    var body: some View {
        let text = feed.text, unit = feed.unit
        ZStack {
            SpeedFace(unit: unit)
            Reading(text: text.speed, size: 83.2, baseline: 179.9, color: Luce.ink)
            // Fuel burns by less than can be seen between two readings.
            FuelArc(percent: feed.shown.fuel.map { ($0 * 5).rounded() / 5 }, label: text.fuelLabel).equatable()
            HubShadow()
            SpeedNeedle(feed: feed)
            NeedleHub(light: feed.light)
        }
        .accessibilityElement()
        .accessibilityLabel("Road speed")
        .accessibilityValue("\(text.speed) \(unit.rawValue), fuel \(text.fuel) percent")
    }
}

struct GForceDial: View {
    let feed: DialFeed
    /// Small slots use larger lettering.
    var small = false

    var body: some View {
        let shown = feed.shown, trail = feed.trail, text = feed.text
        ZStack {
            GForceFace(small: small)
            DialCanvas { c in
                func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: 150 + x * 91, y: 150 - y * 91) }
                func circle(_ p: CGPoint, _ r: Double) -> Path { Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)) }
                if let peak = shown.peakAt { c.stroke(circle(point(peak.x, peak.y), 6.5), with: .color(Luce.Lamp.orange.opacity(0.9)), lineWidth: 1.3) }
                c.stroke(Path { $0.addLines(trail.map { point($0.x, $0.y) }) }, with: .color(Luce.Lamp.orange.opacity(0.28)), lineWidth: 1.5)
                if let x = shown.gx, let y = shown.gy {
                    let now = point(x, y)
                    c.stroke(Path { $0.move(to: Dial.centre); $0.addLine(to: now) }, with: .color(Luce.Lamp.orange), lineWidth: 1)
                    c.fill(circle(now, 11), with: .color(Luce.Lamp.orange.opacity(0.1)))
                    c.fill(circle(now, 4.5), with: .color(Luce.Lamp.orange))
                    c.stroke(circle(now, 4.5), with: .color(Color(dark: 0xf9dfbb, light: 0x9b4b15)), lineWidth: 1)
                }
                c.label(text.peakG, x: 208, y: 97, .plain(small ? 24 : 15), color: Luce.muted)
                c.label(text.g, x: 150, y: 272, .plain(small ? 48 : 31), color: Luce.ink)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("G force")
        .accessibilityValue("\(text.g), peak \(text.peakG)")
    }
}

/// Nine lamps cut into the faceplate above the RPM dial.
struct ShiftLights: View, Equatable {
    let lamps: [ShiftCue.Lamp]
    /// Brighter than anything else on the screen, on phones that can do it, so they show in sunlight.
    var isBoosted = false
    /// How far the row's top is above the dial's, in the dial's 300-space.
    static let rise = 26.0
    private static let k = 1.25, middle = rise - 5.4 - 7.1 * k

    var body: some View {
        GeometryReader { g in
            let unit = g.size.width / 300
            ZStack {
                Holes(count: lamps.count).equatable()
                ForEach(lamps.indices, id: \.self) { i in
                    if let color = lamps[i].color {
                        Lit(color: color, isBoosted: isBoosted).equatable()
                            .frame(width: 2 * Lit.reach * unit, height: 2 * Lit.reach * unit)
                            .position(x: Self.x(i, of: lamps.count) * unit, y: Self.middle * unit)
                            // On at once, because it is a signal; off as quickly as a small lamp cools.
                            .transition(.asymmetric(insertion: .identity, removal: .opacity))
                    }
                }
            }
            .animation(.easeOut(duration: 0.12), value: lamps)
        }
        .aspectRatio(300 / 30, contentMode: .fit)
        .accessibilityHidden(true)
    }

    private static func x(_ i: Int, of count: Int) -> Double { 150 + (Double(i) - Double(count - 1) / 2) * (14.2 * k + 12) }

    /// Unlit, and drawn only once.
    private struct Holes: View, Equatable {
        let count: Int
        var body: some View {
            Canvas { c, size in
                let k = ShiftLights.k, y = ShiftLights.middle
                c.scaleBy(x: size.width / 300, y: size.width / 300)
                for i in 0..<count {
                    let x = ShiftLights.x(i, of: count)
                    func circle(_ r: Double, dy: Double = 0) -> Path { Dial.circle(CGPoint(x: x, y: y + dy * k), r * k) }
                    func vertical(_ colors: [Color], _ r: Double) -> GraphicsContext.Shading {
                        .linearGradient(Gradient(colors: colors), startPoint: CGPoint(x: x, y: y - r * k), endPoint: CGPoint(x: x, y: y + r * k))
                    }
                    c.fill(circle(6.6), with: .color(Color(hex: 0x020405)))
                    c.fill(circle(5.5, dy: 0.8), with: .radialGradient(Gradient(colors: [Color(hex: 0x1c2626), Color(hex: 0x090d0e)]), center: CGPoint(x: x, y: y + 0.8 * k + 1.1 * k), startRadius: 0, endRadius: 6.6 * k))
                    c.fill(circle(6.6), with: vertical([.black.opacity(0.85), .black.opacity(0), .black.opacity(0)], 6.6))
                    c.stroke(circle(7.1), with: vertical([.black, Color(hex: 0x141a1a), Color(hex: 0x8a9591)], 7.1), lineWidth: 1.1 * k)
                }
            }
        }
    }

    /// A lamp behind a small lens: hottest in the middle, with light spilling onto the metal round it.
    private struct Lit: View, Equatable {
        let color: Color
        let isBoosted: Bool
        static let reach = 21.0

        var body: some View {
            GeometryReader { g in
                let unit = g.size.width / (2 * Self.reach), lamp = 6.6 * ShiftLights.k * unit
                ZStack {
                    RadialGradient(stops: [.init(color: color.opacity(0.42), location: 0.36), .init(color: color.opacity(0.13), location: 0.6), .init(color: color.opacity(0), location: 1)],
                                   center: .center, startRadius: 0, endRadius: Self.reach * unit)
                        .mask { Rectangle().overlay { Circle().frame(width: 2 * lamp, height: 2 * lamp).blendMode(.destinationOut) }.compositingGroup() }
                    Circle().fill(color.boosted(isBoosted)).frame(width: 2 * lamp, height: 2 * lamp)
                    Circle().fill(RadialGradient(stops: [.init(color: .white.opacity(0.62), location: 0), .init(color: .white.opacity(0.2), location: 0.5), .init(color: .white.opacity(0), location: 1)], center: UnitPoint(x: 0.5, y: 0.44), startRadius: 0, endRadius: lamp))
                        .frame(width: 2 * lamp, height: 2 * lamp)
                }
                .allowedDynamicRange(isBoosted ? .high : .standard)
            }
        }
    }
}

private extension Color {
    /// Two and a half times as bright as white on the rest of the screen, where the phone allows it.
    func boosted(_ isOn: Bool) -> Color {
        if #available(iOS 26, *), isOn { exposureAdjust(1.3) } else { self }
    }
}

private extension ShiftCue.Lamp {
    var color: Color? {
        switch self {
        case .off: nil
        case .amber: Color(hex: 0xffe77c)
        case .green: Color(hex: 0x74e3a2)
        case .red: Color(hex: 0xff6f60)
        }
    }
}

/// Fades between the normal and shift-now colours.
private struct CueFade<Content: View>: View {
    let cue: Bool
    @ViewBuilder let content: (Bool) -> Content
    var body: some View {
        ZStack {
            if cue { content(true).transition(.opacity) } else { content(false).transition(.opacity) }
        }
        .animation(.linear(duration: 0.15), value: cue)
    }
}

private struct Reading: View, Equatable {
    let text: String
    let size, baseline: Double
    let color: Color
    var tracking = -1.0
    var isMain = true

    var body: some View {
        DialCanvas { c in
            c.label(text, x: 150, y: baseline, isMain ? .reading(size) : .rounded(size), color: color, tracking: isMain ? tracking : max(0, tracking))
        }
    }
}

private struct TachScale: View, Equatable {
    let color, line: Color
    var body: some View {
        DialCanvas { c in
            c.scale(TachFace.scale(color, line), red: false)
            c.label("RPM", x: 150, y: 82, .rounded(13), color: color, tracking: 2.4)
        }
    }
}

private struct TachFace: View {
    static func scale(_ color: Color, _ line: Color) -> GraphicsContext.Scale { .init(max: 8, step: 0.1, major: 1, font: 21, color: color, line: line, redFrom: 6.5) }
    var body: some View {
        DialCanvas { c in
            c.stroke(Dial.arc(137, -136, 136), with: .color(Color(hex: 0x202723)), lineWidth: 1)
            c.stroke(Dial.arc(134, 98, 136), with: .color(Luce.red), lineWidth: 4)
            c.scale(Self.scale(Luce.yellow, Luce.Line.yellow), red: true)
            c.label("× 1000", x: 150, y: 97, .rounded(10), color: Luce.muted, tracking: 1.5)
            c.window(y: 118, width: ReadingWindow.tachWidth, height: 64, corner: 12)
            let gear = Path(roundedRect: CGRect(x: 127, y: 195, width: 46, height: 42), cornerRadius: 3, style: .circular)
            c.fill(gear, with: .color(Color(dark: 0x121711, light: 0xf5edcf)))
            c.stroke(gear, with: .color(Color(dark: 0x8d8e65, light: 0x9b6416)), lineWidth: 0.8)
        }
    }
}

private struct TargetMark: View {
    let angle: Double
    var body: some View {
        DialCanvas { c in
            c.translateBy(x: 150, y: 150)
            c.rotate(by: .degrees(angle))
            c.fill(Path { $0.addLines([CGPoint(x: -4, y: -126), CGPoint(x: 4, y: -126), CGPoint(x: 0, y: -116)]); $0.closeSubpath() }, with: .color(Color(hex: 0xe5dcb5, opacity: 0.6)))
        }
    }
}

// The needles read their own angle, so only they redraw every frame.
private struct TachNeedle: View {
    let feed: DialFeed
    let color: Color
    static let resting = Color(dark: 0xfee678, light: 0x91062a)
    private static let blade = NeedleView.blade(length: 116, width: 2.4, tail: 1)
    var body: some View { NeedleView(angle: feed.tachAngle, color: color, light: feed.light, blade: Self.blade) }
}

private struct SpeedNeedle: View {
    let feed: DialFeed
    private static let blade = NeedleView.blade(length: 124, width: 3.3, tail: 12)
    var body: some View { NeedleView(angle: feed.speedAngle, color: Luce.Lamp.orange, light: feed.light, blade: Self.blade) }
}

private struct SpeedFace: View, Equatable {
    let unit: SpeedUnit
    var body: some View {
        DialCanvas { c in
            let mph = unit == .mph
            c.scale(.init(max: mph ? 160 : 260, step: mph ? 2 : 5, major: mph ? 20 : 40, start: -132, end: 132, radius: 132, labelRadius: 111, font: 19, color: Luce.ink, line: Luce.Line.ink), red: false)
            c.window(y: 110, width: ReadingWindow.speedWidth, height: 80, corner: 14)
            c.label(unit.rawValue, x: 150, y: 203.9, .rounded(15), color: Luce.muted, tracking: 1)
            c.label("E", x: 60, y: 263, .rounded(13), color: Luce.muted)
            c.label("F", x: 240, y: 263, .rounded(13), color: Luce.muted)
        }
    }
}

private struct FuelArc: View, Equatable {
    let percent: Double?
    let label: String
    var body: some View {
        DialCanvas { c in
            c.stroke(Dial.arc(119, 215, 145), with: .color(Color(hex: 0x25372b)), lineWidth: 7)
            if let percent { c.stroke(Dial.arc(119, 215, 215 - percent / 100 * 70), with: .color(Luce.Line.green), lineWidth: 7) }
            for i in 0...43 { c.stroke(Dial.tick(145 + Double(i) * 1.6, 115, 123), with: .color(Color(hex: 0x050807)), lineWidth: 0.8) }
            c.stroke(Dial.tick(215, 111, 128), with: .color(Luce.red), lineWidth: 2)
            c.stroke(Dial.tick(145, 111, 128), with: .color(Luce.Line.ink), lineWidth: 2)
            c.label(label, x: 150, y: 251, .rounded(15), color: Luce.green, tracking: 0.6)
        }
    }
}

private struct GForceFace: View {
    let small: Bool
    var body: some View {
        DialCanvas { c in
            func line(_ a: CGPoint, _ b: CGPoint) -> Path { Path { $0.move(to: a); $0.addLine(to: b) } }
            for i in -10...10 {
                let v = Double(i) / 10, p = 150 + v * 91, big = i % 5 == 0, half: Double = big ? 6 : 3
                let color = big ? Luce.Line.yellow : Color(hex: 0x626262), width = big ? 1.2 : 0.7
                c.stroke(line(CGPoint(x: p, y: 150 - half), CGPoint(x: p, y: 150 + half)), with: .color(color), lineWidth: width)
                c.stroke(line(CGPoint(x: 150 - half, y: p), CGPoint(x: 150 + half, y: p)), with: .color(color), lineWidth: width)
                if big, i != 0 {
                    let label = abs(i) == 10 ? "1.0" : ".5"
                    c.label(label, x: p, y: 170, .plain(13), color: Luce.yellow)
                    c.label(label, x: 168, y: p + 3, .plain(13), color: Luce.muted)
                }
            }
            let box = Path { $0.addLines([CGPoint(x: 58, y: 58), CGPoint(x: 58, y: 242), CGPoint(x: 242, y: 242), CGPoint(x: 242, y: 58)]); $0.closeSubpath() }
            c.stroke(box, with: .color(Color(dark: 0x3d3d3d, light: 0xacb3aa)), style: StrokeStyle(lineWidth: 0.6, dash: [1, 5]))
            for p in [104.0, 196] {
                let dash = StrokeStyle(lineWidth: 0.5, dash: [2, 5])
                c.stroke(line(CGPoint(x: p, y: 58), CGPoint(x: p, y: 242)), with: .color(Color(dark: 0x353535, light: 0xacb3aa)), style: dash)
                c.stroke(line(CGPoint(x: 58, y: p), CGPoint(x: 242, y: p)), with: .color(Color(dark: 0x353535, light: 0xacb3aa)), style: dash)
            }
            c.label("G", x: 92, y: 81, .plain(small ? 24 : 15), color: Luce.muted)
            c.label("FORCE", x: 92, y: 97, .plain(small ? 18 : 12), color: Luce.muted, tracking: 1)
            c.label("PEAK", x: 208, y: 81, .plain(small ? 18 : 12), color: Luce.muted, tracking: 1)
        }
    }
}
