import SwiftUI
import WebKit
import XCTest
@testable import MX5Console

/// Stops the web page and the native window at the same instant, under the same light, and compares the pictures.
/// To keep the pictures, set TEST_RUNNER_MX5_LOOKS to a folder when running xcodebuild.
@MainActor
final class LookTests: XCTestCase {
    private static let size = CGSize(width: 874, height: 402)
    /// The parts of each window, in design pixels.
    private static let edges = ["compass": CGRect(x: 13, y: 13, width: 56, height: 56), "settings": CGRect(x: 805, y: 13, width: 56, height: 56), "previous": CGRect(x: 13, y: 333, width: 78, height: 56),
                                "next": CGRect(x: 783, y: 333, width: 78, height: 56), "dots": CGRect(x: 846, y: 162, width: 18, height: 78), "footer": CGRect(x: 95, y: 345, width: 684, height: 36)]
    private static let mainThree = ["left": CGRect(x: 49, y: 103, width: 220, height: 220), "centre": CGRect(x: 290, y: 28, width: 294, height: 294), "right": CGRect(x: 605, y: 103, width: 220, height: 220)]
    private static func parts(of window: ConsoleWindow) -> [String: CGRect] {
        var parts = edges
        switch window {
        case .drive:
            parts.merge(mainThree) { $1 }
            parts["shift lights"] = CGRect(x: 290, y: 4, width: 294, height: 40)
            parts["small left"] = CGRect(x: 209, y: 16, width: 90, height: 90)
            parts["small right"] = CGRect(x: 575, y: 16, width: 90, height: 90)
        case .engine, .session: parts.merge(mainThree) { $1 }
        case .dynamics: parts.merge(["brake": CGRect(x: 45, y: 80, width: 258, height: 258), "steering": CGRect(x: 308, y: 23, width: 258, height: 258), "wheels": CGRect(x: 571, y: 80, width: 258, height: 258)]) { $1 }
        // Safari's engine draws this rim slightly oval, so compare what is inside it.
        case .school: parts.merge(["score": CGRect(x: 104, y: 60, width: 230, height: 230), "knob": CGRect(x: 430, y: 14, width: 190, height: 98), "downshifts": CGRect(x: 402, y: 118, width: 412, height: 168), "tip": CGRect(x: 402, y: 290, width: 412, height: 42)]) { $1 }
        }
        return parts
    }

    /// A page clock that only moves when told, stopped at early afternoon on a fixed day.
    private static let clock = """
    (() => {
      let now = 1000, id = 0, waiting = new Map();
      const RealDate = Date, noon = RealDate.UTC(2026, 5, 21, 20, 0, 0);
      window.Date = class extends RealDate { constructor(...a) { a.length ? super(...a) : super(noon); } static now() { return noon; } };
      performance.now = () => now;
      window.requestAnimationFrame = f => { waiting.set(++id, f); return id; };
      window.cancelAnimationFrame = i => { waiting.delete(i); };
      // Colours change at once here, so there is no fade to wait for.
      addEventListener('DOMContentLoaded', () => { const s = document.createElement('style'); s.textContent = '*,*::before,*::after{transition:none!important}.toast{display:none!important}body::after{animation:none!important}'; document.head.append(s); });
      window.runFrames = n => { for (let i = 0; i < n; i++) { const all = waiting; waiting = new Map(); all.forEach(f => f(now)); now += 16; } };
    })();
    """

    func testStandingStill() async throws { try await compare(frames: 1100, name: "still") }
    func testShiftWindow() async throws { try await compare(frames: 172, name: "shift", mustCue: true) }
    func testClutchIn() async throws { try await compare(frames: 190, name: "clutch") }
    func testCruise() async throws { try await compare(frames: 2500, name: "cruise") }

    func testEngine() async throws { try await compare(frames: 172, name: "engine", window: .engine) }
    func testSession() async throws { try await compare(frames: 2500, name: "session", window: .session) }
    func testDynamics() async throws { try await compare(frames: 2500, name: "dynamics", window: .dynamics) }
    func testDynamicsBraking() async throws { try await compare(frames: 700, name: "braking", window: .dynamics) }
    func testDriveSchool() async throws { try await compare(frames: 172, name: "school", window: .school) }
    /// Each mode restarts the drive, so the frames after the change are what is compared.
    func testDriveSchoolPerformance() async throws { try await compare(frames: 400, name: "school-perf", window: .school, mode: .perf) }
    func testDriveSchoolEco() async throws { try await compare(frames: 400, name: "school-eco", window: .school, mode: .eco) }
    func testCoolantWarning() async throws { try await compare(frames: 172, name: "warn-coolant", window: .engine, warning: .coolant) }
    func testVoltageWarning() async throws { try await compare(frames: 172, name: "warn-voltage", window: .session, warning: .voltage) }
    func testWarningOnDriving() async throws { try await compare(frames: 172, name: "warn-drive", warning: .voltage) }
    /// Partway through a turn, in both directions and both sizes.
    func testDialTurning() async throws {
        try await compare(frames: 172, name: "roll-left", touch: .drag(.left, by: CGSize(width: -80, height: 0), hold: false))
        try await compare(frames: 172, name: "roll-centre", touch: .drag(.center, by: CGSize(width: 150, height: 0), hold: false))
        try await compare(frames: 172, name: "roll-small", touch: .drag(.miniRight, by: CGSize(width: 30, height: 0), hold: false))
    }
    func testEnlarged() async throws {
        try await compare(frames: 172, name: "large-speed", touch: .tap(.slot(.left)))
        try await compare(frames: 172, name: "large-trip", touch: .tap(.slot(.miniLeft)))
        try await compare(frames: 172, name: "large-steer", window: .dynamics, touch: .tap(.gauge(.steer)))
        try await compare(frames: 172, name: "large-score", window: .school, touch: .tap(.score))
    }
    func testCarrying() async throws { try await compare(frames: 172, name: "carry", touch: .drag(.right, by: CGSize(width: -260, height: -30), hold: true)) }

    private static let partNames: [GaugeSlot: String] = [.left: "left", .center: "centre", .right: "right", .miniLeft: "small left", .miniRight: "small right"]

    private enum Touch {
        case tap(DialID), drag(GaugeSlot, by: CGSize, hold: Bool)

        @MainActor func apply(to web: WKWebView) async throws {
            switch self {
            case .tap(let id):
                let find = if case .slot(let slot) = id { "[data-slot=\"\(slot.rawValue)\"]" } else if id == .score { ".score" } else { "[data-gauge=\"steering and yaw\"]" }
                _ = try await web.evaluateJavaScript("document.querySelector('.instrument\(find)').click(); true")
            case .drag(let slot, let by, let hold):
                let c = DialSpot.slot(slot).centre
                _ = try await web.evaluateJavaScript("""
                Element.prototype.setPointerCapture = () => {};
                window.touchAt = (type, x, y) => (document.querySelector('.instrument[data-slot="\(slot.rawValue)"]')).dispatchEvent(new PointerEvent(type, { bubbles: true, cancelable: true, isPrimary: true, pointerId: 7, button: type === 'pointermove' ? -1 : 0, clientX: x, clientY: y }));
                touchAt('pointerdown', \(c.x), \(c.y)); \(hold ? "runFrames(30);" : "") true
                """)
                if hold { try await Task.sleep(for: .milliseconds(600)) }
                _ = try await web.evaluateJavaScript("touchAt('pointermove', \(c.x + by.width), \(c.y + by.height)); true")
            }
            _ = try await web.evaluateJavaScript("runFrames(40); true")
            try await Task.sleep(for: .milliseconds(900)) // the enlarging runs on the browser's own clock
        }

        @MainActor func apply(to model: DashboardModel) {
            switch self {
            case .tap(let id):
                let c = DialSpot.all(in: model.window).first { $0.id == id }!.centre
                model.stage.touchBegan(at: c, time: 1)
                model.stage.touchEnded(at: c, time: 1.05)
            case .drag(let slot, let by, let hold):
                let c = DialSpot.slot(slot).centre
                model.stage.touchBegan(at: c, time: 1)
                if hold { for _ in 0..<30 { model.tick(0.016) } }
                model.stage.touchMoved(to: CGPoint(x: c.x + by.width, y: c.y + by.height), time: 1.5)
            }
            for _ in 0..<40 { model.tick(0.016) }
        }
    }

    /// The dials that the standard layout does not show in the large and small slots.
    func testOtherDialsInDrivingSlots() async throws {
        for (name, slots) in [("slots1", ["left": "power", "center": "trip", "right": "rev", "mini-left": "load", "mini-right": "coolant"]),
                              ("slots2", ["left": "load", "center": "power", "right": "fuel", "mini-left": "intake", "mini-right": "battery"]),
                              ("slots3", ["left": "battery", "center": "wheels", "right": "coolant", "mini-left": "fuel", "mini-right": "power"]),
                              ("slots4", ["left": "rpm", "center": "gforce", "right": "speed", "mini-left": "gforce", "mini-right": "brake"])] {
            try await compare(frames: 172, name: name, slots: slots)
        }
    }

    private func compare(frames: Int, name: String, window page: ConsoleWindow = .drive, mode: DriveMode = .city, slots: [String: String]? = nil, warning: DriveSimulation.WarningSample? = nil, touch: Touch? = nil, mustCue: Bool = false) async throws {
        let window = try window()
        let bounds = CGRect(origin: .zero, size: Self.size)

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.userContentController.addUserScript(WKUserScript(source: Self.clock, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        if let slots {
            let saved = String(data: try JSONSerialization.data(withJSONObject: ["slots": slots]), encoding: .utf8)!
            configuration.userContentController.addUserScript(WKUserScript(source: "localStorage.setItem('mx5-study-layout-v2', JSON.stringify(\(saved)))", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        configuration.userContentController.addUserScript(WKUserScript(source: ConsolePage.styleScript, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        let web = CanvasWebView(frame: bounds, configuration: configuration)
        web.scrollView.contentInsetAdjustmentBehavior = .never
        window.addSubview(web)
        defer { web.removeFromSuperview() }
        web.loadHTMLString(try ConsolePage.html(), baseURL: ConsolePage.origin)
        for _ in 0..<100 {
            if (try? await web.evaluateJavaScript("typeof runFrames === 'function' && document.readyState === 'complete'")) as? Bool == true { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        // The web page saves nothing between tests, so it always starts in City.
        _ = try await web.evaluateJavaScript("document.getElementById('tab-\(page.rawValue)').click(); true")
        if let warning { _ = try await web.evaluateJavaScript("(e => { e.value = '\(warning.rawValue)'; e.onchange({ target: e }); return true })(document.getElementById('warning-sample'))") }
        if mode != .city { _ = try await web.evaluateJavaScript("document.querySelector('.mode-label[data-mode=\(mode.rawValue)]').click(); true") }
        _ = try await web.evaluateJavaScript("runFrames(\(frames + 1)); true")
        // The knob turns on the browser's own clock; let it settle.
        if mode != .city { try await Task.sleep(for: .milliseconds(1200)) }
        try await touch?.apply(to: web)
        let sun = try await web.evaluateJavaScript("[document.getElementById('sun-dot').getAttribute('cx'), document.getElementById('sun-dot').getAttribute('cy'), document.getElementById('sun-north').getAttribute('transform').match(/-?[\\d.]+/)[0]].map(Number)") as! [Double]
        let vars = try await web.evaluateJavaScript("(() => { const s = getComputedStyle(document.documentElement); return ['--light-angle','--light-x','--light-y','--light-opacity','--gloss-turn'].map(k => parseFloat(s.getPropertyValue(k))); })()")
        let light = try XCTUnwrap(vars as? [Double])
        let color = try await web.evaluateJavaScript("getComputedStyle(document.documentElement).getPropertyValue('--light-color').split(',').map(Number)") as! [Double]
        // A snapshot can miss animated layers, so photograph the screen for touches instead.
        let webPicture = touch == nil ? try await web.takeSnapshot(configuration: nil) : UIGraphicsImageRenderer(bounds: bounds).image { _ in web.drawHierarchy(in: bounds, afterScreenUpdates: true) }

        let model = DashboardModel(layout: GaugeLayout(savedSlots: slots, savedDecks: nil))
        model.window = page
        model.show(warning)
        model.select(mode)
        // The page's review clock: 14:00 by the sun at its default place, on the fixed day.
        model.sky = { SunLight.Sky(date: Date(timeIntervalSince1970: 1_782_073_200)) }
        model.tick(0)
        for _ in 0..<frames { model.tick(0.016) }
        touch?.apply(to: model)
        // The app works out the light for itself; it must land where the page's did.
        let mine = GlassLight(model.sun)
        for (a, b) in zip([mine.angle, mine.x * 100, mine.y * 100, mine.opacity, mine.glossTurn], light) { XCTAssertEqual(a, b, accuracy: 0.02, "\(name): light") }
        XCTAssertEqual(-model.sun.heading, sun[2], accuracy: 0.06)
        XCTAssertEqual(model.compass.sun.x, sun[0], accuracy: 0.04)
        XCTAssertEqual(model.compass.sun.y, sun[1], accuracy: 0.04)
        XCTAssertEqual(color, [255, 245, 224])
        if mustCue { XCTAssertEqual(model.shown.shiftCue, .shift) }
        if page == .drive, slots == nil {
            let webTexts = try await web.evaluateJavaScript("['speed-number','tach-number','tach-gear','g-number'].map(id => document.querySelector(`[id$=\"--${id}\"]`).textContent)") as? [String]
            XCTAssertEqual([model.text.speed, model.text.rpm, model.shown.gearLabel, model.text.g], webTexts)
        }

        let nativePicture = try await picture(of: model, size: Self.size)
        try save(webPicture, "\(name)-web")
        try save(nativePicture, "\(name)-native")
        var parts = Self.parts(of: page)
        if case .tap(let id) = touch {
            // The large dial covers others, so look at it and at the title above it.
            let c = DialDetail.centre(for: DialSpot.all(in: page).first { $0.id == id }!.centre)
            parts = ["large dial": CGRect(x: c.x - 150, y: c.y - 150, width: 300, height: 300), "title": CGRect(x: c.x - 110, y: c.y - 178, width: 220, height: 22)]
        }
        for (dial, area) in parts.sorted(by: { $0.key < $1.key }) {
            let difference = try Self.difference(webPicture, nativePicture, in: area)
            print("LOOK \(name) \(dial) \(String(format: "%.2f", difference))")
            // Black on yellow is the strongest contrast here, and Safari leaves out that needle's shadow.
            // Safari turns a dial without perspective (Chrome and the app show it), paints the large dial's glass flat,
            // and its message while carrying is longer. These limits still catch a missing or misplaced dial.
            let limit = switch touch {
            case .tap: 4.0
            case .drag(let slot, _, let hold): hold || Self.partNames[slot] == dial ? 7.0 : 2.5
            case nil: dial == "score" || dial == "footer" && warning != nil ? 3.5 : 2.5
            }
            XCTAssertLessThan(difference, limit, "\(name): the \(dial) part no longer looks like the web design")
        }
    }

    /// A bigger or smaller iPhone shows the same window, only scaled.
    func testOtherPhoneSizes() async throws {
        let model = DashboardModel()
        for _ in 0..<172 { model.tick(0.016) }
        let reference = try await picture(of: model, size: Self.size)
        for size in [CGSize(width: 956, height: 440), CGSize(width: 844, height: 390)] {
            let whole = try await picture(of: model, size: size)
            try save(whole, "size-\(Int(size.width))")
            // Phones differ slightly in shape, so compare only the part that holds the design.
            let canvas = ConsolePage.frame(in: CGRect(origin: .zero, size: size))
            let other = UIGraphicsImageRenderer(size: canvas.size).image { _ in whole.draw(at: CGPoint(x: -canvas.minX, y: -canvas.minY)) }
            for (dial, area) in Self.parts(of: .drive) { let d = try Self.difference(reference, other, in: area); print("LOOK \(Int(size.width)) \(dial) \(String(format: "%.2f", d))"); // Buttons and dots are small, so half a pixel of rounding counts for more. A missing one scores 10.
                XCTAssertLessThan(d, Self.edges[dial] == nil ? 1.5 : 3, "\(size) \(dial)") }
        }
        // The one supported shape that is taller than the design.
        try save(try await picture(of: model, size: CGSize(width: 667, height: 375)), "size-se")
    }

    private func window() throws -> UIWindow {
        try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first)
    }

    private func picture(of model: DashboardModel, size: CGSize) async throws -> UIImage {
        let bounds = CGRect(origin: .zero, size: size)
        let host = UIHostingController(rootView: ConsoleScreen(model: model, runs: false).ignoresSafeArea())
        host.view.frame = bounds
        host.safeAreaRegions = []
        try window().addSubview(host.view)
        defer { host.view.removeFromSuperview() }
        try await Task.sleep(for: .milliseconds(300))
        return UIGraphicsImageRenderer(bounds: bounds).image { _ in host.view.drawHierarchy(in: bounds, afterScreenUpdates: true) }
    }

    private func save(_ picture: UIImage, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["MX5_LOOKS"] else { return }
        try picture.pngData()?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }

    /// Average difference per colour channel, 0 to 255. One sample covers three design pixels,
    /// so hairline differences in how edges are smoothed do not hide real ones.
    private static func difference(_ a: UIImage, _ b: UIImage, in area: CGRect) throws -> Double {
        let grain = 3.0, width = Int(area.width / grain), height = Int(area.height / grain)
        func pixels(_ image: UIImage) throws -> [UInt8] {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let small = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
                context.cgContext.interpolationQuality = .high
                image.draw(in: CGRect(x: -area.minX / grain, y: -area.minY / grain, width: size.width / grain, height: size.height / grain))
            }
            var data = [UInt8](repeating: 0, count: width * height * 4)
            let context = try XCTUnwrap(CGContext(data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            context.draw(small.cgImage!, in: CGRect(x: 0, y: 0, width: width, height: height))
            return data
        }
        let x = try pixels(a), y = try pixels(b)
        return Double(zip(x, y).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(width * height * 3)
    }
}
