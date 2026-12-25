import XCTest
@testable import MX5Console

/// What the settings change, and what is remembered.
@MainActor
final class SettingsTests: XCTestCase {
    private var defaults: UserDefaults!
    private var model: DashboardModel!

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "MX5SettingsTests")
        defaults.removePersistentDomain(forName: "MX5SettingsTests")
        model = DashboardModel(defaults: defaults)
    }
    override func tearDown() async throws { defaults.removePersistentDomain(forName: "MX5SettingsTests") }
    private func wait(_ seconds: Double) { for _ in 0..<Int((seconds / 0.016).rounded(.up)) { model.tick(0.016) } }

    func testChoicesAreRemembered() {
        XCTAssertEqual(model.theme, .dark)
        XCTAssertEqual(model.unit, .mph)
        XCTAssertEqual(model.backdrop, .matte)
        XCTAssertEqual(model.reflection, 0.45)
        XCTAssertTrue(model.showsCompass)
        model.theme = .light
        model.unit = .kmh
        model.backdrop = .suede
        model.reflection = 0.2
        model.showsCompass = false
        // The web app's own name and value.
        XCTAssertEqual(defaults.string(forKey: "mx5-study-theme-v1"), "light")
        let next = DashboardModel(defaults: defaults)
        XCTAssertEqual(next.theme, .light)
        XCTAssertEqual(next.unit, .kmh)
        XCTAssertEqual(next.backdrop, .suede)
        XCTAssertEqual(next.reflection, 0.2)
        XCTAssertFalse(next.showsCompass)
    }

    func testDamagedSettingsFallBack() {
        defaults.set("sepia", forKey: "mx5-study-theme-v1")
        defaults.set("knots", forKey: "mx5-study-unit")
        defaults.set("paint", forKey: "mx5-study-background") // tried once and not kept
        defaults.set(9.0, forKey: "mx5-study-reflection")
        let next = DashboardModel(defaults: defaults)
        XCTAssertEqual(next.theme, .dark)
        XCTAssertEqual(next.unit, .mph)
        XCTAssertEqual(next.backdrop, .matte)
        XCTAssertEqual(next.reflection, 0.8)
    }

    func testReflectionStrengthReachesTheGlass() {
        model.sky = { SunLight.Sky(date: Date(timeIntervalSince1970: 1_782_073_200)) }
        wait(3)
        let usual = model.light.opacity
        model.reflection = 0
        wait(3)
        XCTAssertGreaterThan(usual, 0.1)
        XCTAssertEqual(model.light.opacity, 0, accuracy: 0.002)
    }

    func testSwipeChoicesKeepOneToFour() {
        let stage = model.stage
        XCTAssertEqual(stage.layout.deck(.miniRight), [.rev, .power])
        stage.toggle(.fuel, in: .miniRight)
        stage.toggle(.rpm, in: .miniRight)
        stage.toggle(.speed, in: .miniRight) // a fifth is refused
        XCTAssertEqual(stage.layout.deck(.miniRight), [.rev, .power, .fuel, .rpm])
        stage.toggle(.rev, in: .miniRight) // taking out the one on show moves to the first left
        XCTAssertEqual(stage.layout[.miniRight], .power)
        for kind in [GaugeKind.fuel, .rpm, .power] { stage.toggle(kind, in: .miniRight) }
        XCTAssertEqual(stage.layout.deck(.miniRight), [.power])
        stage.place(.power, in: .miniRight)
        XCTAssertEqual(DashboardModel(defaults: defaults).layout, stage.layout)
        stage.restoreLayout()
        XCTAssertEqual(stage.layout, .standard)
        XCTAssertEqual(DashboardModel(defaults: defaults).layout, .standard)
    }

    func testArrangingLiftsAtOnceAndTapsDoNothing() {
        let stage = model.stage, left = DialSpot.slot(.left).centre, right = DialSpot.slot(.right).centre
        model.window = .engine
        model.arrange()
        XCTAssertEqual(model.window, .drive)
        stage.touchBegan(at: left, time: 1)
        stage.touchEnded(at: left, time: 1.05)
        XCTAssertNil(stage.detail)
        XCTAssertNil(model.notice)
        stage.touchBegan(at: left, time: 2)
        stage.touchMoved(to: right, time: 2.1)
        XCTAssertEqual(stage.lift?.target, .right)
        stage.touchEnded(at: right, time: 2.2)
        XCTAssertEqual(model.layout[.right], .speed)
        XCTAssertEqual(model.layout[.left], .gforce)
        XCTAssertTrue(stage.isArranging)
        model.window = .engine
        XCTAssertFalse(stage.isArranging)
    }

    func testDownshiftAndRestart() {
        wait(1)
        model.blip()
        wait(0.2)
        XCTAssertNotNil(model.shown.blipTarget)
        model.restart()
        XCTAssertNil(model.shown.blipTarget)
        XCTAssertEqual(model.shown.elapsed, 1722)
        XCTAssertEqual(model.shown.mode, .city)
    }

    func testCompassIsSpoken() {
        var reading = SunCompass.Reading()
        for (point, words) in [(CGPoint(x: 0, y: -9), "Sun ahead"), (CGPoint(x: 9, y: 1), "Sun to the right"), (CGPoint(x: -9, y: 1), "Sun to the left"), (CGPoint(x: 1, y: 9), "Sun behind")] {
            reading.sun = point
            XCTAssertEqual(reading.spoken, words)
        }
    }
}
