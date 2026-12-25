import SwiftUI

/// The whole console: the faceplate, the window in view, and the controls round its edge.
struct ConsoleScreen: View {
    @State var model: DashboardModel
    /// Off when a test steps the drive itself.
    var runs = true
    @State private var phone = PhoneSky()
    @State private var cameraIsRight = false
    @State private var showsSettings = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        GeometryReader { screen in
            let area = DesignCanvas.frame(in: CGRect(origin: .zero, size: screen.size)), px = area.width / DesignCanvas.size.width
            ZStack(alignment: .topLeading) {
                Faceplate(px: px, isLight: model.theme == .light).equatable()
                ZStack(alignment: .topLeading) {
                    SlidingWindows(stage: model.stage, prepares: runs) { WindowPage(window: $0, model: model, px: px) }
                    if let warning = model.warning {
                        WarningBanner(warning: warning, px: px).frame(width: area.width, height: area.height - 22 * px, alignment: .bottom)
                    } else if model.isMissingCar {
                        NoCarBanner(text: model.car.waitingText, px: px).frame(width: area.width, height: area.height - 22 * px, alignment: .bottom)
                    }
                    if !model.isMissingCar { SourceLabel(source: model.source, px: px).equatable().frame(width: area.width, height: area.height - 6 * px, alignment: .bottom) }
                    // Everything above takes its touches through this; everything below has its own.
                    TouchSurface(stage: model.stage, px: px, origin: area.origin)
                        .frame(width: screen.size.width, height: screen.size.height)
                        .offset(x: -area.minX, y: -area.minY)
                        .accessibilityHidden(true)
                    SchoolPage(feed: model.feeds(.school).panel, px: px)
                    controls(px)
                    if let detail = model.stage.detail { EnlargedDial(model: model, detail: detail, px: px) }
                    CarriedDial(model: model, px: px)
                    if let notice = model.notice { Notice(text: notice, px: px).frame(width: area.width, height: area.height - 28 * px, alignment: .bottom) }
                }
                .frame(width: area.width, height: area.height, alignment: .topLeading)
                .offset(x: area.minX, y: area.minY)
                if model.warning != nil { WarningEdge(px: px, isStill: reducesMotion || !runs).allowsHitTesting(false) }
            }
        }
        .environment(\.colorScheme, model.theme == .light ? .light : .dark)
        .sheet(isPresented: $showsSettings) { SettingsPanel(model: model) }
        .background { if runs { CameraSide(isRight: $cameraIsRight) } }
        .onChange(of: reducesMotion, initial: true) { model.reducesMotion = reducesMotion }
        .onChange(of: scenePhase, initial: true) { runs && scenePhase == .active ? start() : stop() }
        // Not when merely inactive: that also happens while iOS asks to pair with the adapter. `start` connects again.
        .onChange(of: scenePhase) { if scenePhase == .background { model.car.disconnect() } }
        .onChange(of: model.window) { AccessibilityNotification.Announcement("\(model.window.name) window").post() }
        .onDisappear { stop() }
    }

    private func start() {
        #if DEBUG
        // `-MX5Date 2026-06-21T20:20:00Z` shows the light at another moment.
        phone.fixedDate = UserDefaults.standard.string(forKey: "MX5Date").flatMap { try? Date($0, strategy: .iso8601) }
        #endif
        model.sky = { [phone] in phone.sky }
        model.push = { [phone] in phone.push }
        model.brightestGain = {
            guard let screen = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first?.screen else { return (1, 1) }
            return (screen.currentEDRHeadroom, screen.potentialEDRHeadroom)
        }
        phone.start()
        model.start()
        UIApplication.shared.isIdleTimerDisabled = true
    }

    private func stop() {
        guard runs else { return }
        model.stop()
        phone.stop()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: Controls

    /// How far the corner buttons sit from the screen's edges, to clear its rounded corners.
    static let cornerInset = 15.0

    private func controls(_ px: CGFloat) -> some View {
        let size = DesignCanvas.size, inset = Self.cornerInset, d = CornerFace.size
        return ZStack(alignment: .topLeading) {
            if model.showsCompass { LiveCompass(model: model).offset(x: inset * px, y: inset * px) }
            SettingsButton { model.stage.touchCancelled(); showsSettings = true }.offset(x: (size.width - inset - d) * px, y: inset * px)
            WindowButton(destination: model.window.previous, isNext: false) { model.stage.go(by: -1) }
                .offset(x: inset * px, y: (size.height - inset - d) * px)
            WindowButton(destination: model.window.next, isNext: true) { model.stage.go(by: 1) }
                .offset(x: (size.width - inset - 73.6) * px, y: (size.height - inset - d) * px)
            if model.stage.isArranging {
                if model.stage.lift == nil { ArrangeTip(text: "Drag one dial onto another to swap their choices", px: px) }
                DoneButton(px: px) { model.stage.isArranging = false }.offset(x: 74 * px, y: 24 * px)
            }
            // On the side away from the front camera.
            WindowDots(window: model.window).equatable()
                .frame(width: 12 * px, height: 72 * px)
                .offset(x: (cameraIsRight ? 14 : 849) * px, y: 165 * px)
        }
        .environment(\.designPixel, px)
    }
}

/// The compass turns with the car, so it reads its own direction: otherwise every turn would check the whole screen for changes.
private struct LiveCompass: View {
    let model: DashboardModel
    var body: some View { SunCompass(reading: model.compass).equatable() }
}

/// One window's dials and the readings below them.
private struct WindowPage: View, Equatable {
    let window: ConsoleWindow
    let model: DashboardModel
    let px: CGFloat

    nonisolated static func == (a: Self, b: Self) -> Bool { a.window == b.window && a.model === b.model && a.px == b.px }

    var body: some View {
        let feeds = model.feeds(window)
        ZStack(alignment: .topLeading) {
            if window == .drive {
                let centre = DialSpot.slot(.center), width = centre.width * px
                LiveShiftLights(feed: feeds.line)
                    .frame(width: width)
                    .offset(x: centre.x * px, y: centre.y * px - width * ShiftLights.rise / 300)
            }
            ForEach(DialSpot.all(in: window), id: \.id) { PlacedDial(feed: feeds.dials[$0.id]!, spot: $0, px: px) }
            // A message about the car or a warning takes its place.
            if model.warning == nil, !model.isMissingCar {
                Footer(window: window, feed: feeds.line)
                    .frame(width: Footer.frame.width * px, height: Footer.frame.height * px)
                    .offset(x: Footer.frame.minX * px, y: Footer.frame.minY * px)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private struct LiveShiftLights: View {
        let feed: DialFeed
        var body: some View { ShiftLights(lamps: feed.shown.lamps, gain: feed.model.lampGain).equatable() }
    }
}

/// The part of Drive School that has buttons, so it sits above the surface that takes the dials' touches. Also kept ready.
private struct SchoolPage: View {
    let feed: DialFeed
    let px: CGFloat
    var body: some View {
        let stage = feed.stage, shift = stage.windowsInView.first { $0.window == .school }?.shift
        SchoolPanel(feed: feed)
            .environment(\.designPixel, px * DialSpot.enlarged)
            .offset(x: (SchoolPanel.origin.x + (shift ?? 2) * DesignCanvas.size.width) * px, y: SchoolPanel.origin.y * px)
            .allowsHitTesting(shift != nil)
            .accessibilityHidden(stage.window != .school)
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

/// Takes the footer's place while the car is chosen but silent, so that dashes are never a mystery.
private struct NoCarBanner: View {
    let text: String
    let px: CGFloat
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12 * px) {
            Text("NO CAR DATA").font(.system(size: 13 * px, weight: .heavy)).tracking(1.3 * px)
            Text(text).font(.system(size: 14 * px, weight: .medium))
        }
        .foregroundStyle(.black)
        .padding(EdgeInsets(top: 7 * px, leading: 18 * px, bottom: 8 * px, trailing: 18 * px))
        .background(RoundedRectangle(cornerRadius: 8 * px).fill(Color(hex: 0xfee678)).shadow(color: .black.opacity(0.6), radius: 9 * px, y: 4 * px))
        .accessibilityElement(children: .combine)
        .onAppear { AccessibilityNotification.Announcement("No car data. \(text)").post() }
    }
}

/// Always says whether the gauges show the simulated drive or the car.
private struct SourceLabel: View, Equatable {
    let source: DriveSource
    let px: CGFloat
    var body: some View {
        HStack(spacing: 5 * px) {
            Circle().fill(source == .car ? Luce.green : Luce.muted).frame(width: 4.5 * px, height: 4.5 * px)
            // Until the readings have been compared with the car itself.
            Text(source == .car ? "FROM THE CAR · READINGS NOT CHECKED YET" : "DEMO · SIMULATED DRIVE")
                .font(.custom("Helvetica Neue", fixedSize: 9 * px)).tracking(1.1 * px)
                .foregroundStyle(source == .car ? Luce.green : Luce.muted)
        }
        .accessibilityElement(children: .combine)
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

/// Ends rearranging.
private struct DoneButton: View {
    let px: CGFloat
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text("Done arranging")
                .font(.system(size: 12 * px))
                .foregroundStyle(Color(hex: 0xe5e8e6))
                .padding(.horizontal, 14 * px)
                .frame(height: 34 * px)
                .background(Color(hex: 0x202b27), in: .capsule)
                .overlay(Capsule().strokeBorder(Color(hex: 0xa2bbb0), lineWidth: px))
                .contentShape(.capsule.inset(by: -6 * px))
        }
        .buttonStyle(.plain)
    }
}

/// A short message at the bottom of the screen.
private struct Notice: View {
    let text: String
    let px: CGFloat
    var body: some View {
        Text(text)
            .font(.custom("Helvetica Neue", fixedSize: 12 * px))
            .foregroundStyle(Color(dark: 0xeee5b8, light: 0x242b26))
            .padding(.horizontal, 20 * px)
            .padding(.vertical, 13 * px)
            .background(RoundedRectangle(cornerRadius: 6 * px).fill(Color(dark: 0x252a1b, light: 0xf5edcf, opacity: 0.96)).shadow(color: .black.opacity(0.53), radius: 17 * px, y: 8 * px))
            .overlay(RoundedRectangle(cornerRadius: 6 * px).strokeBorder(Color(dark: 0x676b4b, light: 0x9b6416), lineWidth: px))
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
    let isLight: Bool
    @Environment(\.displayScale) private var scale

    nonisolated static func == (a: Self, b: Self) -> Bool { a.px == b.px && a.isLight == b.isLight }

    var body: some View {
        Canvas(opaque: true) { c, size in
            let all = Path(CGRect(origin: .zero, size: size)), w = size.width, h = size.height
            c.fill(all, with: .color(Color(dark: 0x25282a, light: 0xd8d8d3)))
            if let grain = BrushedMetal.grain {
                var brushed = c
                brushed.opacity = isLight ? 0.09 : 0.1
                brushed.fill(all, with: .tiledImage(Image(decorative: grain, scale: scale)))
            }
            func stops(_ base: Color, _ list: [(Double, Double)]) -> Gradient { Gradient(stops: list.map { .init(color: base.opacity($0.0), location: $0.1) }) }
            if isLight {
                c.fill(all, with: .linearGradient(stops(.white, [(0.3, 0), (0, 0.4)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                c.fill(all, with: .linearGradient(stops(.black, [(0, 0.4), (0.05, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            } else {
                c.fill(all, with: .linearGradient(stops(.white, [(0, 0), (0.028, 0.3), (0.04, 0.48), (0.02, 0.66), (0, 1)]), startPoint: .zero, endPoint: CGPoint(x: w, y: 0)))
                c.fill(all, with: .linearGradient(stops(.white, [(0.055, 0), (0.012, 0.22), (0, 0.45)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                c.fill(all, with: .linearGradient(stops(.black, [(0, 0.45), (0.1, 0.78), (0.2, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            }
            c.translateBy(x: w * 0.5, y: h * 0.44)
            c.scaleBy(x: w * 0.78, y: h * 0.92)
            c.fill(Path(CGRect(x: -2, y: -2, width: 4, height: 4)), with: .radialGradient(isLight ? stops(Color(hex: 0x3c423e), [(0, 0.55), (0.16, 1)]) : stops(.black, [(0, 0.52), (0.34, 1)]), center: .zero, startRadius: 0, endRadius: 1))
        }
        .accessibilityHidden(true)
    }
}
