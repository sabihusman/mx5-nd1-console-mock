import SwiftUI

/// The whole console: the faceplate, the window in view, and the controls round its edge.
struct ConsoleScreen: View {
    @State var model: DashboardModel
    /// Off when a test steps the drive itself.
    var runs = true
    @State private var cameraIsRight = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    /// The web design enlarges each window's contents by this much, rims and shadows included.
    static let enlarged = 1.035

    var body: some View {
        GeometryReader { screen in
            let area = ConsolePage.frame(in: CGRect(origin: .zero, size: screen.size)), px = area.width / ConsolePage.canvas.width
            ZStack(alignment: .topLeading) {
                Faceplate(px: px).equatable()
                ZStack(alignment: .topLeading) {
                    contents(px)
                    if let warning = model.warning {
                        WarningBanner(warning: warning, px: px).frame(width: area.width, height: area.height - 22 * px, alignment: .bottom)
                    } else {
                        Footer(window: model.window, text: model.text)
                            .frame(width: Footer.frame.width * px, height: Footer.frame.height * px)
                            .offset(x: Footer.frame.minX * px, y: Footer.frame.minY * px)
                    }
                    controls(px)
                    if let notice = model.notice { Notice(text: notice, px: px).frame(width: area.width, height: area.height - 28 * px, alignment: .bottom) }
                }
                .frame(width: area.width, height: area.height, alignment: .topLeading)
                .offset(x: area.minX, y: area.minY)
                if model.warning != nil { WarningEdge(px: px, isStill: reducesMotion || !runs).allowsHitTesting(false) }
            }
        }
        .environment(\.colorScheme, .dark)
        .background { if runs { CameraSide(isRight: $cameraIsRight) } }
        .onChange(of: reducesMotion, initial: true) { model.reducesMotion = reducesMotion }
        .onChange(of: scenePhase, initial: true) { runs && scenePhase == .active ? model.start() : model.stop() }
        .onDisappear { model.stop() }
    }

    // MARK: Dials

    /// Left edge, top edge and diameter in design pixels.
    private struct Spot { let x, y, d: Double }
    private static let left = Spot(x: 49.91, y: 103.12, d: 210.72), centre = Spot(x: 290.78, y: 28.78, d: 282.55), right = Spot(x: 606, y: 103.12, d: 210.72)
    private static let slots: [(slot: GaugeSlot, spot: Spot)] = [
        (.left, left), (.center, centre), (.right, right),
        (.miniLeft, Spot(x: 209.39, y: 16.59, d: 86.07)), (.miniRight, Spot(x: 575.53, y: 16.59, d: 86.07)),
    ]

    @ViewBuilder private func contents(_ px: CGFloat) -> some View {
        switch model.window {
        case .drive:
            let width = Self.centre.d * Self.enlarged * px
            ShiftLights(lamps: model.shown.lamps)
                .equatable()
                .frame(width: width)
                .offset(x: Self.centre.x * px, y: Self.centre.y * px - width * ShiftLights.rise / 300)
            ForEach(Self.slots, id: \.slot) { slot, spot in
                let kind = model.layout[slot], small = slot == .miniLeft || slot == .miniRight, deck = model.layout.deck(slot)
                place(spot, px, style: small && kind == .trip && model.warning != nil ? .warning : kind.glass, rim: small ? 4 : 5, alert: isAlert(kind)) {
                    ZStack {
                        GaugeFace(kind: kind, model: model, small: small)
                        DeckDots(count: deck.count, current: deck.firstIndex(of: kind) ?? 0, small: small).equatable()
                    }
                }
            }
        case .engine: three(px, .load, .coolant, .intake)
        case .session:
            place(Self.left, px) { GaugeFace(kind: .fuel, model: model) }
            place(Self.centre, px) { TripComputerFace(text: model.text) }
            place(Self.right, px, alert: isAlert(.battery)) { GaugeFace(kind: .battery, model: model) }
        case .dynamics:
            place(Spot(x: 45.77, y: 80.27, d: 248), px) { GaugeFace(kind: .brake, model: model) }
            place(Spot(x: 308.66, y: 23.35, d: 248), px) { GaugeFace(kind: .steer, model: model) }
            place(Spot(x: 571.55, y: 80.27, d: 248), px) { GaugeFace(kind: .wheels, model: model) }
        case .school:
            place(Spot(x: 60.26, y: 16.77, d: 305.76), px, style: .score) { ScoreFace(text: model.text) }
            SchoolPanel(model: model)
                .environment(\.designPixel, px * Self.enlarged)
                .offset(x: SchoolPanel.origin.x * px, y: SchoolPanel.origin.y * px)
        }
    }

    @ViewBuilder private func three(_ px: CGFloat, _ a: GaugeKind, _ b: GaugeKind, _ c: GaugeKind) -> some View {
        place(Self.left, px) { GaugeFace(kind: a, model: model) }
        place(Self.centre, px, alert: isAlert(b)) { GaugeFace(kind: b, model: model) }
        place(Self.right, px) { GaugeFace(kind: c, model: model) }
    }

    private func isAlert(_ kind: GaugeKind) -> Bool { model.warning?.gauge == kind }

    private func place(_ spot: Spot, _ px: CGFloat, style: GlassStyle = .dark, rim: CGFloat = 5, alert: Bool = false, @ViewBuilder face: () -> some View) -> some View {
        let middle = spot.x + spot.d * Self.enlarged / 2
        return DialFrame(diameter: spot.d, light: model.light, shift: (middle / ConsolePage.canvas.width - 0.5) * 2, isMoving: model.isMoving, style: style, rim: rim, isAlert: alert, face: face)
            .environment(\.designPixel, px * Self.enlarged)
            .offset(x: spot.x * px, y: spot.y * px)
    }

    // MARK: Controls

    /// How far the corner buttons sit from the screen's edges, to clear its rounded corners.
    static let cornerInset = 15.0

    private func controls(_ px: CGFloat) -> some View {
        let size = ConsolePage.canvas, inset = Self.cornerInset, d = CornerFace.size
        return ZStack(alignment: .topLeading) {
            SunCompass(reading: model.compass).equatable().offset(x: inset * px, y: inset * px)
            SettingsFace().offset(x: (size.width - inset - d) * px, y: inset * px)
            WindowButton(destination: model.window.previous, isNext: false) { model.window = model.window.previous }
                .offset(x: inset * px, y: (size.height - inset - d) * px)
            WindowButton(destination: model.window.next, isNext: true) { model.window = model.window.next }
                .offset(x: (size.width - inset - 73.6) * px, y: (size.height - inset - d) * px)
            // On the side away from the front camera.
            WindowDots(window: model.window).equatable()
                .frame(width: 12 * px, height: 72 * px)
                .offset(x: (cameraIsRight ? 14 : 849) * px, y: 165 * px)
        }
        .environment(\.designPixel, px)
    }
}

/// Which dial of its stack a slot is showing.
private struct DeckDots: View, Equatable {
    let count, current: Int
    let small: Bool
    var body: some View {
        DialCanvas { c in
            for i in 0..<count {
                c.fill(Dial.circle(CGPoint(x: 150 + (Double(i) - Double(count - 1) / 2) * 18, y: 290), small ? 6 : 3.5), with: .color(i == current ? Luce.yellow : Color(hex: 0x87928b, opacity: 0.4)))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Takes the footer's place while a reading needs attention.
private struct WarningBanner: View {
    let warning: DriveWarning
    let px: CGFloat
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 14 * px) {
            Text(warning.label).font(.system(size: 15 * px, weight: .heavy)).tracking(1.3 * px)
            Text("\(warning.value) \(warning.unit)").font(.system(size: 20 * px, weight: .medium).monospacedDigit())
        }
        .foregroundStyle(.white)
        .padding(EdgeInsets(top: 6 * px, leading: 18 * px, bottom: 7 * px, trailing: 18 * px))
        .background(RoundedRectangle(cornerRadius: 8 * px).fill(Luce.red).shadow(color: .black.opacity(0.6), radius: 9 * px, y: 4 * px))
        .accessibilityElement(children: .combine)
        .onAppear { AccessibilityNotification.Announcement("\(warning.label.capitalized), \(warning.value) \(warning.unit)").post() }
    }
}

/// A red border round the whole screen. It pulses three times, then stays lit.
private struct WarningEdge: View {
    let px: CGFloat
    let isStill: Bool
    @State private var pulses = 0
    var body: some View {
        Rectangle().fill(.clear)
            .overlay(Rectangle().inset(by: -50 * px).stroke(Luce.alarm.opacity(0.35), lineWidth: 100 * px).blur(radius: 19 * px))
            .overlay(Rectangle().strokeBorder(Luce.alarm, lineWidth: 3 * px))
            .clipped()
            .keyframeAnimator(initialValue: 1.0, trigger: pulses) { view, opacity in view.opacity(opacity) } keyframes: { _ in
                KeyframeTrack(\.self) {
                    CubicKeyframe(0.25, duration: 0.55); CubicKeyframe(1, duration: 0.55)
                    CubicKeyframe(0.25, duration: 0.55); CubicKeyframe(1, duration: 0.55)
                    CubicKeyframe(0.25, duration: 0.55); CubicKeyframe(1, duration: 0.55)
                }
            }
            .onAppear { if !isStill { pulses += 1 } }
            .accessibilityHidden(true)
    }
}

/// A short message at the bottom of the screen.
private struct Notice: View {
    let text: String
    let px: CGFloat
    var body: some View {
        Text(text)
            .font(.custom("Helvetica Neue", fixedSize: 12 * px))
            .foregroundStyle(Color(hex: 0xeee5b8))
            .padding(.horizontal, 20 * px)
            .padding(.vertical, 13 * px)
            .background(RoundedRectangle(cornerRadius: 6 * px).fill(Color(hex: 0x252a1b, opacity: 0.96)).shadow(color: .black.opacity(0.53), radius: 17 * px, y: 8 * px))
            .overlay(RoundedRectangle(cornerRadius: 6 * px).strokeBorder(Color(hex: 0x676b4b), lineWidth: px))
            .allowsHitTesting(false)
    }
}

/// Watches which side the front camera is on. Turning the phone end over end changes neither
/// size nor layout, so SwiftUI does not report it.
private struct CameraSide: UIViewRepresentable {
    @Binding var isRight: Bool

    func makeUIView(context: Context) -> Watcher { Watcher { side in if side != isRight { isRight = side } } }
    func updateUIView(_ view: Watcher, context: Context) {}

    final class Watcher: UIView {
        private let report: (Bool) -> Void
        private var observation: NSKeyValueObservation?

        init(report: @escaping (Bool) -> Void) {
            self.report = report
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }
        required init?(coder: NSCoder) { nil }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            observation = window?.windowScene?.observe(\.effectiveGeometry, options: .initial) { [weak self] scene, _ in
                DispatchQueue.main.async { self?.report(scene.effectiveGeometry.interfaceOrientation == .landscapeLeft) }
            }
        }
    }
}

/// Brushed satin aluminium, lit from above.
private struct Faceplate: View, Equatable {
    let px: CGFloat
    var body: some View {
        Canvas(opaque: true) { c, size in
            let all = Path(CGRect(origin: .zero, size: size)), w = size.width, h = size.height
            c.fill(all, with: .color(Color(hex: 0x25282a)))
            // The brushing: three fine lines, repeated from the bottom up.
            var y = h
            while y > 0 {
                for (from, to, color) in [(0, 0.5, Color.white.opacity(0.022)), (0.5, 1.3, .black.opacity(0.03)), (1.3, 2.9, .white.opacity(0.008))] {
                    c.fill(Path(CGRect(x: 0, y: y - to * px, width: w, height: (to - from) * px)), with: .color(color))
                }
                y -= 2.9 * px
            }
            func stops(_ base: Color, _ list: [(Double, Double)]) -> Gradient { Gradient(stops: list.map { .init(color: base.opacity($0.0), location: $0.1) }) }
            c.fill(all, with: .linearGradient(stops(.white, [(0, 0), (0.028, 0.3), (0.04, 0.48), (0.02, 0.66), (0, 1)]), startPoint: .zero, endPoint: CGPoint(x: w, y: 0)))
            c.fill(all, with: .linearGradient(stops(.white, [(0.055, 0), (0.012, 0.22), (0, 0.45)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            c.fill(all, with: .linearGradient(stops(.black, [(0, 0.45), (0.1, 0.78), (0.2, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            c.translateBy(x: w * 0.5, y: h * 0.44)
            c.scaleBy(x: w * 0.78, y: h * 0.92)
            c.fill(Path(CGRect(x: -2, y: -2, width: 4, height: 4)), with: .radialGradient(stops(.black, [(0, 0.52), (0.34, 1)]), center: .zero, startRadius: 0, endRadius: 1))
        }
        .accessibilityHidden(true)
    }
}
