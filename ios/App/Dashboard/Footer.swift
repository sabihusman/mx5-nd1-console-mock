import SwiftUI

/// The readings along the bottom of each window.
struct Footer: View {
    static let frame = CGRect(x: 59, y: 346, width: 756, height: 35)
    let window: ConsoleWindow
    let feed: DialFeed
    private var text: ReadingText { feed.text }

    private enum Item: Equatable {
        case value(String, String, small: String = "")
        case clutch(Bool?)
    }

    private var items: [Item] {
        let clutch = Item.clutch(text.drive.clutch)
        let common: [Item] = [.value("SPEED", text.stripSpeed), .value("RPM", text.stripRPM)]
        return switch window {
        case .drive: [.value("COOLANT", text.stripCoolant), .value("INTAKE", text.stripIntake), .value("THROTTLE", text.stripThrottle), clutch]
        case .engine: common + [.value("GEAR", text.drive.gear)] + (text.drive.source == .demo ? [.value("DEMO", "", small: "OBD VALUES")] : [])
        case .session: common + [.value("PEAK", text.stripPeak)]
        case .dynamics: [.value("O2 DOWN", text.oxygen), .value("MAP", text.manifold), .value("BARO", text.barometer), .value("LAMBDA", text.lambda), .value("EST OIL", text.oil)]
        // The web design's fixed sample figures for smoothness and coasting, which the app cannot measure yet.
        case .school where text.drive.source == .demo: [.value("SMOOTHNESS", "94", small: " / 100"), .value("COASTING", "18", small: " %"), .value("SESSION", text.stripMPG), clutch]
        case .school: common + [.value("THROTTLE", text.stripThrottle), clutch]
        }
    }

    private static func clutchText(_ pressed: Bool?) -> String { pressed.map { $0 ? "CLUTCH PRESSED" : "CLUTCH RELEASED" } ?? "CLUTCH —" }

    var body: some View {
        let items = items
        Line(items: items, engine: window == .engine, tight: window == .dynamics)
            .accessibilityElement()
            .accessibilityLabel(items.map { item in
                switch item {
                case let .value(name, value, extra): name.capitalized + " " + value + extra
                case let .clutch(pressed): Self.clutchText(pressed).capitalized
                }
            }.joined(separator: ", "))
    }

    private struct Line: View, Equatable {
        let items: [Item]
        let engine, tight: Bool

        var body: some View {
            Canvas { c, size in
                c.scaleBy(x: size.width / Footer.frame.width, y: size.width / Footer.frame.width)
                c.translateBy(x: -Footer.frame.minX, y: -Footer.frame.minY)
                // An engraved groove.
                c.fill(Path(CGRect(x: 59, y: 346, width: 756, height: 1)), with: .color(Color(dark: 0x0b0d0e, light: 0x747e75, lightOpacity: 1.0 / 3)))
                c.fill(Path(CGRect(x: 59, y: 347, width: 756, height: 1)), with: .color(Color(dark: 0xffffff, light: 0xffffff, opacity: 0.07, lightOpacity: 0)))

                let gap = tight ? 16.0 : 26, inner = 7.0
                let small = Lettering.plain(engine ? 12 : 11), large = Lettering.plain(engine ? 18 : 17), baseline = engine ? 370.4 : 370.0
                func width(_ s: String, _ l: Lettering, _ tracking: Double = 0) -> Double { s.isEmpty ? 0 : c.resolve(Text(s).font(l.font).tracking(tracking)).measure(in: CGSize(width: 1000, height: 100)).width }
                func width(of item: Item) -> Double {
                    switch item {
                    case let .value(name, value, extra): width(name, small, 1.1) + inner + width(value, large) + width(extra, small)
                    case let .clutch(pressed): 11 + width(Footer.clutchText(pressed), small, 1.1)
                    }
                }
                var x = 437 - (items.map(width).reduce(0, +) + Double(items.count - 1) * (2 * gap + 1)) / 2
                for (i, item) in items.enumerated() {
                    switch item {
                    case let .value(name, value, extra):
                        var at = x + c.label(name, x: x, y: baseline, small, color: Color(dark: engine ? 0xcacaca : 0xa9b1aa, light: 0x454d47), tracking: 1.1, align: .leading) + inner
                        if !value.isEmpty { at += c.label(value, x: at, y: baseline, large, color: Color(dark: 0xe6eadf, light: 0x18181a), align: .leading) }
                        if !extra.isEmpty { c.label(extra, x: at, y: baseline, small, color: Color(dark: 0xa9b1aa, light: 0x454d47), align: .leading) }
                    case let .clutch(pressed):
                        let color = pressed.map { $0 ? Luce.clutch : Color(dark: 0xfee678, light: 0x9b6416) } ?? Luce.muted
                        c.fill(Path(ellipseIn: CGRect(x: x, y: 362.75, width: 5, height: 5)), with: .color(pressed.map { $0 ? Luce.clutch : Luce.Lamp.yellow } ?? Luce.muted))
                        c.label(Footer.clutchText(pressed), x: x + 11, y: 367.75, small, color: color, tracking: 1.1, align: .leading)
                    }
                    x += width(of: item) + gap
                    if i < items.count - 1 { c.fill(Path(CGRect(x: x, y: 355, width: 1, height: 18)), with: .color(Color(dark: 0x2b302c, light: 0x747e75, lightOpacity: 1.0 / 3))) }
                    x += 1 + gap
                }
            }
    }
    }
}

/// Five holes cut into the dash; the one for the window in view is lit.
struct WindowDots: View, Equatable {
    let window: ConsoleWindow

    var body: some View {
        Canvas { c, size in
            let k = size.width / 12
            c.scaleBy(x: k, y: k)
            for (i, w) in ConsoleWindow.allCases.enumerated() {
                let y = 2 + Double(i) * 15
                func hole(_ dy: Double) -> Path { Path(ellipseIn: CGRect(x: 2, y: y + dy, width: 8, height: 8)) }
                c.fill(hole(-0.8), with: .color(Color(dark: 0, light: 0x7b837d)))
                c.fill(hole(0.9), with: .color(Color(dark: 0x8a9591, light: 0xffffff, opacity: 0.65, lightOpacity: 1)))
                if w == window { c.fill(hole(0), with: .color(Color(dark: 0xffe77c, light: 0xd2901f))); continue }
                c.fill(hole(0), with: .radialGradient(Gradient(colors: [Color(dark: 0x1c2626, light: 0x454c47), Color(dark: 0x090d0e, light: 0x454c47)]), center: CGPoint(x: 6, y: y + 5.1), startRadius: 0, endRadius: 6.5))
                // Shadow under the upper lip.
                var lip = c
                lip.clip(to: hole(0))
                lip.addFilter(.blur(radius: 0.8 * k))
                lip.fill(Path { $0.addRect(CGRect(x: -4, y: y - 6, width: 20, height: 22)); $0.addPath(hole(2.4)) }, with: .color(Color(dark: 0, light: 0, opacity: 0.93, lightOpacity: 0.6)), style: FillStyle(eoFill: true))
            }
        }
        .accessibilityHidden(true)
    }
}
