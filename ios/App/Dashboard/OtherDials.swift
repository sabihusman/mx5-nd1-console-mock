import SwiftUI

/// The face of any dial. Small slots show one large figure where the full face would be too fine to read.
struct GaugeFace: View {
    let kind: GaugeKind
    let feed: DialFeed
    var small = false

    var body: some View {
        let text = feed.text, r = feed.shown
        switch kind {
        case .speed: SpeedDial(feed: feed)
        case .rpm: TachDial(feed: feed)
        case .gforce: GForceDial(feed: feed, small: small)
        case .load: labelled("Engine load", "\(text.load) percent") { small ? AnyView(CompactFace(title: "LOAD", value: text.load, unit: "%")) : AnyView(LoadDial(feed: feed)) }
        case .coolant: labelled("Coolant temperature", "\(text.coolant) degrees Celsius") { small ? AnyView(CompactFace(title: "COOLANT", value: text.coolant, unit: "°C")) : AnyView(CoolantFace(text: text, celsius: r.coolant)) }
        case .intake: labelled("Intake air temperature", "\(text.intake) degrees Celsius") { small ? AnyView(CompactFace(title: "INTAKE", value: text.intake, unit: "°C", color: Luce.clutch)) : AnyView(IntakeFace(text: text, celsius: r.intake)) }
        case .fuel: labelled("Fuel reserve", "\(text.fuel) percent") { small ? AnyView(CompactFace(title: "FUEL", value: text.fuel, unit: "%", color: Luce.green)) : AnyView(FuelFace(text: text, percent: r.fuel)) }
        case .battery: labelled("Battery voltage", "\(text.volts) volts") { small ? AnyView(CompactFace(title: "BATTERY", value: text.volts, unit: "V")) : AnyView(BatteryFace(text: text, volts: r.volts)) }
        case .brake: labelled("Brake pressure", "\(text.brake) bar") { BrakeFace(text: text, bar: r.chassis.brakeBar) }
        case .steer: labelled("Steering and yaw", "\(text.steering) steering, \(text.yaw) yaw") { SteeringFace(text: text, steering: r.chassis.steering, yaw: r.chassis.yaw) }
        case .wheels: labelled("Individual wheel speeds", text.wheels.joined(separator: ", ") + " " + feed.unit.rawValue) { WheelsFace(text: text) }
        case .trip:
            labelled("Trip summary", "\(text.distance) \(feed.unit.distance), max \(text.maxSpeed) \(feed.unit.rawValue), average \(text.averageSpeed) \(feed.unit.rawValue), \(text.mpg) US MPG") {
                small ? AnyView(feed.warning.map { CompactFace(title: $0.short, value: $0.value, unit: $0.unit, color: .white, isWarning: true) } ?? CompactFace(title: "TRIP", value: text.shortDistance, unit: feed.unit.distance)) : AnyView(TripFace(text: text))
            }
        case .rev: labelled("Rev match score", "\(text.revMatch) out of 100") { RevMatchFace(text: text) }
        case .power: labelled("Simulated estimated power", "\(text.horsepower) horsepower, torque \(text.torque) pound-feet") { PowerFace(text: text, power: r.illustration?.power).environment(\.colorScheme, .dark) }
        }
    }

    private func labelled(_ name: String, _ value: String, @ViewBuilder face: () -> some View) -> some View {
        face().spoken(name, value)
    }
}

private extension View {
    /// Describes a dial by its own outline; a turning needle would otherwise stretch it.
    func spoken(_ name: String, _ value: String) -> some View {
        accessibilityHidden(true).overlay { Color.clear.accessibilityElement().accessibilityLabel(name).accessibilityValue(value) }
    }
}

extension GaugeKind {
    var glass: GlassStyle {
        switch self {
        case .trip: .trip
        case .rev: .revMatch
        case .power: .power
        default: .dark
        }
    }
}

private struct CompactFace: View {
    let title, value, unit: String
    var color = Luce.ink
    var isWarning = false
    var body: some View {
        ReadingCanvas(title, value, unit, isWarning ? "warning" : "") { c in
            c.label(title, x: 150, y: 88, .plain(36), color: isWarning ? .white : Luce.muted, tracking: 1.5)
            c.label(value, x: 150, y: 196, .plain(104), color: color)
            c.label(unit, x: 150, y: 246, .plain(36), color: isWarning ? .white : Luce.muted)
        }
    }
}

// MARK: Engine

private struct LoadDial: View {
    let feed: DialFeed
    var body: some View {
        let text = feed.text, bars = Int(((feed.shown.load ?? 0) / 10).rounded(.up))
        ZStack {
            LoadScale()
            ReadingCanvas(text.load, text.airflow, String(bars)) { c in
                c.reading(text.load, unit: "%", baseline: 214, size: 46, height: 48)
                for i in 0..<10 {
                    c.fill(Path(roundedRect: CGRect(x: 91 + Double(i) * 12, y: 241, width: 9, height: 14), cornerRadius: 1.2), with: .color(Luce.Lamp.yellow.opacity(i < bars ? 1 : 0.14)))
                }
                c.label(text.airflow, x: 150, y: 281, .plain(17), color: Luce.ink)
            }
            LoadNeedle(feed: feed)
            LoadHub()
        }
    }
}

private struct LoadScale: View {
    var body: some View {
        DialCanvas { c in
            c.scale(.init(max: 100, step: 2, major: 20, radius: 129, labelRadius: 109, font: 21, color: Luce.orange, line: Luce.Lamp.orange, lettering: { .condensed($0) }), red: false)
            c.label("ENGINE", x: 150, y: 97, .plain(19), color: Luce.ink, tracking: 1.5)
            c.label("LOAD", x: 150, y: 118, .plain(19), color: Luce.ink, tracking: 1.5)
            let tray = Path(roundedRect: CGRect(x: 82, y: 235, width: 136, height: 26), cornerRadius: 5, style: .circular)
            c.fill(tray, with: .color(Color(hex: 0x161b1c)))
            c.stroke(tray, with: .color(Luce.dark), lineWidth: 0.8)
        }
    }
}

private struct LoadNeedle: View {
    let feed: DialFeed
    private static let blade = Path {
        $0.move(to: CGPoint(x: 148.05, y: 165))
        for (x, y) in [(147.0, 140.0), (149, 34)] { $0.addLine(to: CGPoint(x: x, y: y)) }
        $0.addQuadCurve(to: CGPoint(x: 151, y: 34), control: CGPoint(x: 150, y: 32))
        for (x, y) in [(153.0, 140.0), (151.95, 165)] { $0.addLine(to: CGPoint(x: x, y: y)) }
        $0.closeSubpath()
    }
    var body: some View { NeedleView(angle: feed.loadAngle, color: Color(hex: 0xe55518), light: feed.light, blade: Self.blade) }
}

private struct LoadHub: View {
    var body: some View {
        DialCanvas { c in
            c.fill(Dial.circle(Dial.centre, 9), with: .color(Color(hex: 0x191d1b)))
            c.stroke(Dial.circle(Dial.centre, 9), with: .color(Color(hex: 0x4d554c)), lineWidth: 0.9)
            c.fill(Dial.circle(Dial.centre, 3), with: .color(Color(hex: 0xe55518)))
        }
    }
}

private struct CoolantFace: View {
    let text: ReadingText
    let celsius: Double?
    var body: some View {
        ReadingCanvas(text.coolant, text.coolantStatus, text.ignition, ReadingCanvas.step(celsius, 0.05), text.drive.warning?.gauge == .coolant ? "warning" : "") { c in
            c.label("COOLANT", x: 150, y: 91, .plain(20), color: Luce.ink, tracking: 1.4)
            c.stroke(Dial.arc(105, -122, 122), with: .color(Color(hex: 0x273a40)), lineWidth: 12)
            c.stroke(Dial.arc(105, -122, -80), with: .color(Luce.blue), lineWidth: 12)
            c.stroke(Dial.arc(105, 86, 122), with: .color(Luce.red), lineWidth: 12)
            // A cold engine reads below the scale.
            let angle = celsius.map { -122 + (WebMath.clamp($0, 40, 120) - 40) / 80 * 244 }
            if let angle, angle > -80 { c.stroke(Dial.arc(105, -80, angle), with: .color(Luce.Line.ink), lineWidth: 12) }
            for v in stride(from: 40, through: 120, by: 10) {
                let a = -122 + Double(v - 40) / 80 * 244, hot = v >= 110, big = v % 20 == 0
                c.stroke(Dial.tick(a, 116, 124), with: .color(hot ? Luce.red : Color(hex: 0x95acb3)), lineWidth: big ? 2 : 1)
                if big { let p = Dial.point(87, a); c.label(String(v), x: p.x, y: p.y + 6, .plain(19), color: hot ? Luce.red : Luce.ink) }
            }
            if let angle {
                let dot = Dial.circle(Dial.point(105, angle), 6)
                c.fill(dot, with: .color(Color(dark: 0xd8eef0, light: 0xf3f1e8)))
                c.stroke(dot, with: .color(Color(dark: 0x0b1c21, light: 0x353b37)), lineWidth: 2)
            }
            c.reading(text.coolant, unit: "°C", baseline: 166, size: 46, height: 50)
            c.label(text.coolantStatus, x: 150, y: 220, .plain(19), color: text.drive.warning?.gauge == .coolant ? Color(hex: 0xff8d84) : celsius == nil ? Luce.muted : Luce.clutch, tracking: 0.8)
            c.label(text.ignition, x: 150, y: 252, .plain(19), color: Luce.ink)
        }
    }
}

private struct IntakeFace: View {
    let text: ReadingText
    let celsius: Double?
    var body: some View {
        ReadingCanvas(text.intake, text.airFuel, ReadingCanvas.step(celsius, 0.2)) { c in
            func bar(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path { Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: min(r, w / 2, h / 2), style: .circular) }
            c.label("INTAKE AIR", x: 150, y: 52, .plain(20), color: Luce.clutch, tracking: 1.2)
            c.fill(bar(127, 86, 46, 139, 23), with: .color(Color(hex: 0x172a25)))
            c.stroke(bar(127, 86, 46, 139, 23), with: .color(Color(hex: 0x3d6758)), lineWidth: 0.8)
            c.fill(bar(142, 100, 16, 109, 8), with: .color(Color(hex: 0x07110d)))
            let top = celsius.map { 208 - WebMath.clamp($0, 0, 60) / 60 * 108 }
            if let top { c.fill(bar(142, top, 16, 208 - top, 6), with: .color(Luce.Lamp.clutch)) }
            c.fill(Dial.circle(CGPoint(x: 150, y: 210), 16), with: .color(Luce.Lamp.clutch.opacity(top == nil ? 0.2 : 1)))
            if let top { c.fill(Path { $0.addLines([CGPoint(x: 176, y: top), CGPoint(x: 185, y: top - 6), CGPoint(x: 185, y: top + 6)]); $0.closeSubpath() }, with: .color(Luce.Lamp.clutch)) }
            for v in stride(from: 0, through: 60, by: 10) {
                let y = 208 - Double(v) / 60 * 108, big = v % 20 == 0
                c.stroke(Dial.line(101, y, big ? 113 : 109, y), with: .color(Color(hex: 0x7b9b88)), lineWidth: 1)
                if big { c.label(String(v), x: 83, y: y + 6, .plain(19), color: Luce.clutch) }
            }
            c.label(text.intake, x: 221, y: 166, .plain(36), color: Luce.clutch)
            c.label("°C", x: 220, y: 191, .plain(19), color: Luce.ink)
            c.label(text.airFuel, x: 150, y: 262, .plain(19), color: Luce.ink)
        }
    }
}

// MARK: Session

private struct FuelFace: View {
    let text: ReadingText
    let percent: Double?
    var body: some View {
        ReadingCanvas(text.fuel, text.range, ReadingCanvas.step(percent, 0.1)) { c in
            c.label("FUEL", x: 150, y: 88, .plain(14), color: Luce.green, tracking: 2)
            c.stroke(Dial.arc(112, -131, 131), with: .color(Color(hex: 0x223529)), lineWidth: 15)
            if let percent { c.stroke(Dial.arc(112, -131, -131 + percent / 100 * 262), with: .color(Luce.Line.green), lineWidth: 15) }
            c.stroke(Dial.arc(112, -131, -115), with: .color(Luce.red), lineWidth: 15)
            for a in stride(from: -131.0, through: 131, by: 3) { c.stroke(Dial.tick(a, 103, 120), with: .color(Color(hex: 0x060b08)), lineWidth: 1) }
            c.label("E", x: 59, y: 234, .plain(13), color: Luce.muted)
            c.label("F", x: 241, y: 234, .plain(13), color: Luce.muted)
            c.reading(text.fuel, unit: "%", baseline: 163, size: 62, color: Luce.green, height: 62, corner: 14)
            c.label(text.range, x: 150, y: 223, .plain(25), color: Luce.ink)
            c.label("EST. RANGE", x: 150, y: 244, .plain(12), color: Luce.muted, tracking: 1.5)
        }
    }
}

struct TripComputerFace: View {
    let text: ReadingText
    var body: some View {
        ReadingCanvas(text.distance, text.unit.rawValue, text.averageSpeed, text.mpg, text.duration) { c in
            c.label("THIS SESSION", x: 150, y: 43, .plain(13), color: Luce.muted, tracking: 2)
            c.label(text.distance, x: 150, y: 116, .plain(66), color: Luce.ink)
            c.label(text.unit.distanceTitle, x: 150, y: 141, .plain(13), color: Luce.muted, tracking: 2)
            for line in [Dial.line(55, 157, 245, 157), Dial.line(150, 157, 150, 234), Dial.line(55, 234, 245, 234)] { c.stroke(line, with: .color(Color(hex: 0x48523e)), lineWidth: 0.6) }
            c.label("AVG. SPEED", x: 98, y: 180, .plain(11), color: Luce.green, tracking: 1)
            c.label(text.averageSpeed, x: 98, y: 209, .plain(26), color: Luce.ink)
            c.label("AVG. MPG", x: 204, y: 180, .plain(11), color: Luce.green, tracking: 1)
            c.label(text.mpg, x: 204, y: 209, .plain(26), color: Luce.ink)
            c.label(text.duration, x: 150, y: 265, .plain(20), color: Luce.ink)
        }
        .accessibilityElement()
        .accessibilityLabel("Session trip computer")
        .accessibilityValue("\(text.distance) \(text.unit.distanceTitle.lowercased()), average \(text.averageSpeed) \(text.unit.rawValue), \(text.mpg) MPG, \(text.duration)")
    }
}

private struct BatteryFace: View {
    let text: ReadingText
    let volts: Double?
    var body: some View {
        let bars = Int((((volts ?? 11) - 11) / 4 * 9).rounded(.up))
        ReadingCanvas(text.volts, text.batteryStatus, String(bars)) { c in
            c.label("ELECTRICAL", x: 207, y: 104, .plain(13), color: Luce.ink, tracking: 1.6)
            let box = Path(roundedRect: CGRect(x: 56, y: 56, width: 74, height: 190), cornerRadius: 7, style: .circular)
            c.fill(box, with: .color(Color(dark: 0x0f1822, light: 0xd7e0df)))
            c.stroke(box, with: .color(Color(dark: 0x45627b, light: 0x5c737a)), lineWidth: 1.4)
            c.fill(Path(roundedRect: CGRect(x: 80, y: 45, width: 26, height: 11), cornerRadius: 3, style: .circular), with: .color(Color(hex: 0x45627b)))
            for i in 0..<9 {
                c.fill(Path(roundedRect: CGRect(x: 65, y: 223 - Double(i) * 19.2, width: 56, height: 14), cornerRadius: 1.5), with: .color(Luce.Line.ink.opacity(i < bars ? 0.9 : 0.16)))
            }
            c.label(text.volts, x: 207, y: 160, .plain(50), color: Luce.ink)
            c.label("VOLTS", x: 207, y: 183, .plain(13), color: Luce.muted, tracking: 1.5)
            c.label(text.batteryStatus, x: 207, y: 216, .plain(14), color: volts.map { $0 < 12.2 ? Luce.alarm : Luce.green } ?? Luce.muted, tracking: 1.2)
            c.label("12 V SYSTEM", x: 207, y: 235, .plain(11), color: Luce.muted, tracking: 1)
        }
    }
}

// MARK: Dynamics

private struct BrakeFace: View {
    let text: ReadingText
    let bar: Double?
    var body: some View {
        ZStack {
            Scale()
            ReadingCanvas(text.brake, ReadingCanvas.step(bar, 0.1)) { c in
                if let bar {
                    let angle = -128 + WebMath.clamp(bar, 0, 100) / 100 * 256
                    c.stroke(Dial.arc(111, -128, angle), with: .color(Luce.Line.coral), lineWidth: 11)
                    Self.ticks(c)
                    c.stroke(Dial.tick(angle, 115, 132), with: .color(Luce.Line.ink), lineWidth: 6)
                }
                c.reading(text.brake, unit: "bar", baseline: 180, size: 54, height: 58, corner: 14)
            }
        }
    }

    private static func ticks(_ c: GraphicsContext) {
        for i in 0...50 { c.stroke(Dial.tick(-128 + Double(i) * 256 / 50, 104, 118), with: .color(Color(hex: 0x070a0b)), lineWidth: 1.5) }
    }

    private struct Scale: View {
        var body: some View {
            DialCanvas { c in
                c.stroke(Dial.arc(111, -128, 128), with: .color(Luce.Line.dim), lineWidth: 11)
                BrakeFace.ticks(c)
                for v in stride(from: 0, through: 100, by: 10) {
                    let a = -128 + Double(v) / 100 * 256, big = v % 50 == 0
                    c.stroke(Dial.tick(a, 121, big ? 134 : 128), with: .color(Luce.Line.ink), lineWidth: big ? 1.8 : 1)
                    if big { let p = Dial.point(139, a); c.label(String(v), x: p.x, y: p.y + 4, .plain(13), color: Luce.ink) }
                }
                c.label("BRAKE", x: 150, y: 246, .plain(14), color: Luce.coral, tracking: 1.5)
            }
        }
    }
}

private struct SteeringFace: View {
    let text: ReadingText
    let steering, yaw: Double?
    var body: some View {
        ReadingCanvas(text.steering, text.yaw, ReadingCanvas.step(steering, 0.5), ReadingCanvas.step(yaw, 0.1)) { c in
            for (cy, color, marker, value, limit) in [(130.0, Luce.Line.yellow, Luce.Lamp.yellow, steering, 180.0), (247, Luce.Line.ice, Luce.Line.ice, yaw, 30)] {
                // Each scale is part of a circle with its own centre, lower than the dial's.
                var arcs = c
                arcs.translateBy(x: 0, y: cy - 150)
                arcs.stroke(Dial.arc(102, -63, 63), with: .color(Luce.Line.dim), lineWidth: 8)
                let angle = value.map { WebMath.clamp($0, -limit, limit) / limit * 63 }
                if let angle, angle != 0 { arcs.stroke(Dial.arc(102, min(0, angle), max(0, angle)), with: .color(color), lineWidth: 8) }
                for i in 0...36 { arcs.stroke(Dial.tick(-63 + Double(i) * 126 / 36, 97, 108), with: .color(Color(hex: 0x070a0b)), lineWidth: 1.6) }
                for a in [-63.0, 0, 63] { arcs.stroke(Dial.tick(a, 111, 119), with: .color(Luce.Line.ink), lineWidth: 1) }
                if let angle {
                    arcs.translateBy(x: 150, y: 150)
                    arcs.rotate(by: .degrees(angle))
                    arcs.fill(Path { $0.addLines([CGPoint(x: -5, y: -121), CGPoint(x: 5, y: -121), CGPoint(x: 0, y: -112)]); $0.closeSubpath() }, with: .color(marker))
                }
            }
            c.label("0", x: 150, y: 20, .plain(12), color: Luce.muted)
            c.label("−180", x: 57, y: 91, .plain(10), color: Luce.muted)
            c.label("+180", x: 243, y: 91, .plain(10), color: Luce.muted)
            c.label(text.steering, x: 150, y: 100, .plain(38), color: Luce.ink)
            c.label("STEERING", x: 150, y: 121, .plain(11), color: Luce.yellow, tracking: 1.1)
            c.label("0", x: 150, y: 140, .plain(11), color: Luce.muted)
            c.label("−30", x: 56, y: 205, .plain(10), color: Luce.muted)
            c.label("+30", x: 244, y: 205, .plain(10), color: Luce.muted)
            c.label(text.yaw, x: 150, y: 225, .plain(32), color: Luce.ink)
            c.label("YAW", x: 150, y: 248, .plain(11), color: Luce.ice, tracking: 1.6)
        }
    }
}

private struct WheelsFace: View {
    let text: ReadingText
    private static let spots = [("FL", 84.0, 125.0), ("FR", 216, 125), ("RL", 84, 231), ("RR", 216, 231)]
    var body: some View {
        let speeds = text.wheels
        ZStack {
            Car(unit: text.unit)
            ReadingCanvas(speeds.joined(separator: " ")) { c in
                for (i, spot) in Self.spots.enumerated() { c.label(speeds[i], x: spot.1, y: spot.2, .plain(29), color: Luce.clutch) }
            }
        }
    }

    private struct Car: View, Equatable {
        let unit: SpeedUnit
        var body: some View {
            DialCanvas { c in
                c.label("WHEEL SPEED", x: 150, y: 44, .plain(13), color: Luce.ink, tracking: 1)
                c.label(unit.rawValue, x: 150, y: 64, .plain(12), color: Luce.muted)
                for line in [Dial.line(30, 156, 270, 156), Dial.line(150, 85, 150, 268)] { c.stroke(line, with: .color(Color(hex: 0x555a58)), lineWidth: 0.7) }
                // The picture is 979 by 1606, fitted into a 54 by 96 space.
                let height = 54.0 * 1606 / 979
                c.draw(Image("WheelCar"), in: CGRect(x: 123, y: 162 - height / 2, width: 54, height: height))
                for spot in WheelsFace.spots { c.label(spot.0, x: spot.1, y: spot.2 - 27, .plain(12), color: Luce.muted) }
            }
        }
    }
}

// MARK: Driving extras

private struct TripFace: View {
    let text: ReadingText
    var body: some View {
        ReadingCanvas(text.distance, text.unit.rawValue, text.maxSpeed, text.averageSpeed, text.mpg) { c in
            c.label("THIS TRIP", x: 150, y: 41, .plain(14), color: Luce.muted, tracking: 1.6)
            c.label(text.distance, x: 150, y: 88, .plain(54), color: Luce.ink)
            c.label(text.unit.distance, x: 150, y: 109, .plain(17), color: Luce.muted)
            for y in [121.0, 209] { c.stroke(Dial.line(44, y, 256, y), with: .color(Color(hex: 0x666d66)), lineWidth: 0.9) }
            c.label("MAX SPEED", x: 89, y: 143, .plain(14), color: Luce.green)
            c.label("AVG SPEED", x: 211, y: 143, .plain(14), color: Luce.green)
            c.label(text.maxSpeed, x: 89, y: 180, .plain(40), color: Luce.ink)
            c.label(text.averageSpeed, x: 211, y: 180, .plain(40), color: Luce.ink)
            c.label(text.unit.rawValue, x: 150, y: 199, .plain(12), color: Luce.muted)
            c.label("AVG MPG", x: 150, y: 230, .plain(15), color: Color(dark: 0xfee678, light: 0x9b6416))
            c.label(text.mpg, x: 150, y: 270, .plain(38), color: Luce.ink)
        }
    }
}

private struct RevMatchFace: View {
    let text: ReadingText
    var body: some View {
        ReadingCanvas(text.revMatch) { c in
            c.label("REV MATCH", x: 150, y: 91, .plain(36), color: Luce.dark, tracking: 0.3)
            c.label(text.revMatch, x: 150, y: 211, .plain(105), color: Luce.dark)
        }
    }
}

/// Simulated, never a measurement.
private struct PowerFace: View {
    let text: ReadingText
    let power: DemoPower?
    var body: some View {
        ReadingCanvas(text.horsepower, text.torque, ReadingCanvas.step(power?.hp, 0.25), ReadingCanvas.step(power?.torque, 0.25)) { c in
            for (value, color, side) in [(power?.hp, Luce.alarm, 1.0), (power?.torque, Luce.yellow, -1)] {
                let filled = min(1, max(0, value ?? 0) / 200) * 12
                for i in 0..<12 {
                    let from = side * (-150 + Double(i) * 10), share = WebMath.clamp(filled - Double(i), 0, 1)
                    c.stroke(Dial.arc(125, from, from + side * 7.5), with: .color(Color(hex: 0x394548)), lineWidth: 11)
                    if share > 0 { c.stroke(Dial.arc(125, from, from + side * 7.5 * share), with: .color(color), lineWidth: 9) }
                }
            }
            c.label("HP", x: 150, y: 64, .plain(34), color: Luce.alarm)
            c.label(text.horsepower, x: 150, y: 130, .plain(70), color: Luce.alarm)
            c.stroke(Dial.line(90, 147, 210, 147), with: .color(Color(hex: 0x5d6663)), lineWidth: 0.8)
            c.label("TQ · LB-FT", x: 150, y: 180, .plain(27), color: Luce.yellow)
            c.label(text.torque, x: 150, y: 244, .plain(70), color: Luce.yellow)
        }
    }
}

// MARK: Drive School

struct ScoreFace: View {
    let text: ReadingText
    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 300
            ZStack {
                ReadingCanvas(text.modeTitle, text.modeScore, text.scoreTitle, text.sideScore.title, text.sideScore.value, text.shiftCount) { c in
                    c.scale(.init(max: 100, step: 1, major: 10, start: -144, end: 144, radius: 133, labelRadius: 113, font: 16, color: Luce.dark, lettering: { .condensed($0) }), red: false)
                    c.label("DRIVE SCHOOL", x: 150, y: 72, .plain(13), color: Luce.dark, tracking: 1.5)
                    c.label(text.modeTitle, x: 150, y: 94, .plain(11), color: Luce.dark, tracking: 2)
                    c.label(text.modeScore, x: 150, y: 146, .plain(42), color: Luce.dark)
                    c.label(text.scoreTitle, x: 150, y: 178, .plain(10), color: Luce.dark, tracking: 1.6)
                    for (x, title, value, tracking) in [(106.0, text.sideScore.title, text.sideScore.value, 0.2), (194, "SHIFTS", text.shiftCount, 0.5)] {
                        c.fill(Dial.circle(CGPoint(x: x, y: 213), 27), with: .color(Color(hex: 0x23261c)))
                        c.label(title, x: x, y: 204, .plain(7.5), color: Color(hex: 0xe4e1c4), tracking: tracking)
                        c.label(value, x: x, y: 229, .plain(22), color: Luce.Lamp.yellow)
                    }
                }
                DialCanvas { c in
                    c.fill(Path { $0.addLines([CGPoint(x: 148, y: 150), CGPoint(x: 150, y: 25), CGPoint(x: 152, y: 150)]); $0.closeSubpath() }, with: .color(Luce.red))
                    c.fill(Dial.circle(Dial.centre, 4), with: .color(Luce.red))
                }
                .shadow(color: .black.opacity(0.733), radius: k, x: k, y: 3 * k)
                .rotationEffect(.degrees(-144 + Double(text.score ?? 0) / 100 * 288))
            }
        }
        .spoken("Drive School score", "\(text.modeScore) out of 100, \(text.modeTitle.lowercased()), rev match \(text.revMatch), \(text.shiftCount) shifts")
    }
}
