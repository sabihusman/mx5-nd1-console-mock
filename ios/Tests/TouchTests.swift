import XCTest
@testable import MX5Console

/// Fingers on the dials: what turns, opens, swaps and changes window, and what is remembered.
@MainActor
final class TouchTests: XCTestCase {
    private var defaults: UserDefaults!
    private var model: DashboardModel!
    private var stage: DialStage { model.stage }
    private var clock = 10.0

    override func setUp() async throws {
        defaults = UserDefaults(suiteName: "MX5TouchTests")
        defaults.removePersistentDomain(forName: "MX5TouchTests")
        model = DashboardModel(defaults: defaults)
    }
    override func tearDown() async throws { defaults.removePersistentDomain(forName: "MX5TouchTests") }

    private func wait(_ seconds: Double) { for _ in 0..<Int((seconds / 0.016).rounded(.up)) { model.tick(0.016); clock += 0.016 } }

    /// Drags in even steps, one per frame, then lets go.
    private func drag(from start: CGPoint, by d: CGSize, over seconds: Double, hold: Double = 0, pause: Double = 0) {
        stage.touchBegan(at: start, time: clock)
        wait(hold)
        let steps = max(1, Int(seconds / 0.016))
        for i in 1...steps {
            wait(0.016)
            stage.touchMoved(to: CGPoint(x: start.x + d.width * Double(i) / Double(steps), y: start.y + d.height * Double(i) / Double(steps)), time: clock)
        }
        wait(pause)
        stage.touchEnded(at: CGPoint(x: start.x + d.width, y: start.y + d.height), time: clock)
    }
    private func centre(_ slot: GaugeSlot) -> CGPoint { DialSpot.slot(slot).centre }

    func testSwipeTurnsADialAndIsRemembered() {
        drag(from: centre(.left), by: CGSize(width: -130, height: 5), over: 0.4)
        wait(1.5)
        XCTAssertNil(stage.roll)
        XCTAssertEqual(model.layout[.left], .coolant)
        XCTAssertEqual(model.window, .drive)
        XCTAssertEqual(DashboardModel(defaults: defaults).layout, model.layout)
        drag(from: centre(.left), by: CGSize(width: 130, height: 5), over: 0.4)
        wait(1.5)
        XCTAssertEqual(model.layout[.left], .speed)
    }

    func testShortSlowSwipeTurnsBackButAFlickGoesOn() {
        drag(from: centre(.right), by: CGSize(width: -60, height: 0), over: 0.5, pause: 0.2)
        wait(1.5)
        XCTAssertEqual(model.layout[.right], .gforce)
        drag(from: centre(.right), by: CGSize(width: -60, height: 0), over: 0.08)
        wait(1.5)
        XCTAssertEqual(model.layout[.right], .brake)
    }

    func testSwipeOnTheDashOrOtherWindowsChangesWindow() {
        drag(from: CGPoint(x: 160, y: 60), by: CGSize(width: -60, height: 0), over: 0.3)
        XCTAssertEqual(model.window, .engine)
        drag(from: DialSpot.all(in: .engine)[1].centre, by: CGSize(width: 60, height: 0), over: 0.3)
        XCTAssertEqual(model.window, .drive)
        drag(from: CGPoint(x: 160, y: 60), by: CGSize(width: -30, height: 80), over: 0.3)
        XCTAssertEqual(model.window, .drive)
    }

    func testCornerButtonsSlideTheWindowsAcross() {
        XCTAssertEqual(stage.windowsInView.map(\.window), [.drive])
        stage.go(by: 1)
        XCTAssertEqual(model.window, .engine)
        XCTAssertEqual(stage.shift, 1)
        var last = stage.shift
        for _ in 0..<8 {
            wait(0.016)
            XCTAssertLessThan(stage.shift, last)
            last = stage.shift
            XCTAssertEqual(stage.windowsInView.map(\.window), [.drive, .engine])
            XCTAssertEqual(stage.windowsInView[1].shift - stage.windowsInView[0].shift, 1, accuracy: 1e-9)
        }
        // Turning back part way carries on from where the windows are.
        let engineWas = stage.shift
        stage.go(by: -1)
        XCTAssertEqual(model.window, .drive)
        XCTAssertEqual(stage.windowsInView.first { $0.window == .engine }!.shift, engineWas, accuracy: 1e-9)
        wait(1.3)
        XCTAssertEqual(stage.shift, 0)
        XCTAssertEqual(stage.windowsInView.map(\.window), [.drive])
        // Round the end of the row, and faster than the slide can keep up.
        for _ in 0..<7 { stage.go(by: -1); wait(0.03) }
        XCTAssertEqual(model.window, .dynamics)
        wait(1.3)
        XCTAssertEqual(stage.windowsInView.map(\.window), [.dynamics])
    }

    func testTheWindowFollowsTheFinger() {
        let start = CGPoint(x: 160, y: 60)
        stage.touchBegan(at: start, time: clock)
        for dx in stride(from: -10.0, through: -110, by: -10) { wait(0.016); stage.touchMoved(to: CGPoint(x: start.x + dx, y: start.y), time: clock) }
        XCTAssertEqual(stage.shift, -90.0 / 874, accuracy: 1e-9)
        XCTAssertEqual(stage.windowsInView.map(\.window), [.drive, .engine])
        // Interrupted: the window goes back.
        stage.touchCancelled()
        wait(1.3)
        XCTAssertEqual(stage.shift, 0)
        XCTAssertEqual(model.window, .drive)
        // Let go with a flick, it keeps the finger's speed instead of starting again from still.
        drag(from: start, by: CGSize(width: -200, height: 0), over: 0.2)
        XCTAssertEqual(model.window, .engine)
        let was = stage.shift
        wait(0.016)
        XCTAssertGreaterThan(was - stage.shift, 0.015)
        var lowest = stage.shift
        for _ in 0..<80 { wait(0.016); lowest = min(lowest, stage.shift) }
        XCTAssertEqual(lowest, 0, "It must not shoot past its place")
        stage.go(by: -1)
        // From still, it starts gently.
        wait(0.016)
        XCTAssertLessThan(abs(stage.shift + 1), 0.015)
        wait(1.3)
        // A dial sliding by cannot be opened.
        stage.go(by: 1)
        wait(0.05)
        drag(from: DialSpot.all(in: .engine)[1].centre, by: .zero, over: 0.03)
        XCTAssertNil(stage.detail)
    }

    func testTapEnlargesForFiveSecondsOrUntilTapped() {
        stage.touchBegan(at: centre(.miniRight), time: clock); wait(0.05)
        stage.touchEnded(at: centre(.miniRight), time: clock)
        XCTAssertEqual(stage.detail?.id, .slot(.miniRight))
        wait(4.8)
        XCTAssertEqual(stage.detail?.progress ?? 0, 1, accuracy: 0.001)
        wait(0.7)
        XCTAssertNil(stage.detail)
        stage.open(DialSpot.slot(.left)); wait(1)
        stage.close(); wait(0.4)
        XCTAssertNil(stage.detail)
        // Closing partway through opening starts from where it is.
        stage.open(DialSpot.slot(.left)); wait(0.1)
        let before = stage.detail!.progress
        stage.close()
        XCTAssertEqual(stage.detail!.progress, before, accuracy: 0.001)
        wait(0.4)
        XCTAssertNil(stage.detail)
    }

    func testHoldingSwapsTwoStacks() {
        let from = centre(.left), to = centre(.miniRight)
        drag(from: from, by: CGSize(width: to.x - from.x, height: to.y - from.y), over: 0.3, hold: 0.5)
        XCTAssertEqual(model.layout[.left], .rev)
        XCTAssertEqual(model.layout[.miniRight], .speed)
        XCTAssertEqual(model.layout.deck(.miniRight), [.speed, .coolant, .intake, .fuel])
        XCTAssertEqual(stage.flight(of: .left)!.scale, 86.07 / 210.72, accuracy: 0.001)
        wait(0.5)
        XCTAssertNil(stage.swap)
        XCTAssertEqual(DashboardModel(defaults: defaults).layout, model.layout)
    }

    func testDroppingNowhereOrASecondFingerChangesNothing() {
        let before = model.layout
        drag(from: centre(.left), by: CGSize(width: -10, height: -95), over: 0.3, hold: 0.5)
        XCTAssertEqual(model.notice, "Layout unchanged. Drop onto another dial.")
        stage.touchBegan(at: centre(.left), time: clock); wait(0.5)
        XCTAssertNotNil(stage.lift)
        stage.touchCancelled()
        XCTAssertNil(stage.lift)
        stage.touchBegan(at: centre(.center), time: clock)
        stage.touchMoved(to: CGPoint(x: centre(.center).x + 200, y: centre(.center).y), time: clock); wait(0.1)
        stage.touchCancelled(); wait(1.5)
        XCTAssertNil(stage.roll)
        XCTAssertEqual(model.layout, before)
    }

    func testReduceMotionSkipsTheAnimations() {
        model.reducesMotion = true
        drag(from: centre(.left), by: CGSize(width: -30, height: 0), over: 0.3)
        XCTAssertEqual(model.layout[.left], .coolant)
        stage.open(DialSpot.slot(.left))
        XCTAssertEqual(stage.detail?.progress, 1)
        stage.close()
        XCTAssertNil(stage.detail)
        stage.close()
        wait(0.05)
        stage.go(by: 1)
        XCTAssertEqual(stage.windowsInView.map(\.window), [.engine])
    }

    func testLeavingTheWindowPutsEverythingBack() {
        stage.open(DialSpot.slot(.left))
        model.window = .engine
        XCTAssertNil(stage.detail)
    }

    func testDamagedSavedLayoutIsRepaired() {
        defaults.set("{\"slots\":{\"left\":\"power\",\"center\":\"nonsense\"}}", forKey: "mx5-study-layout-v2")
        let layout = DashboardModel(defaults: defaults).layout
        XCTAssertEqual(layout[.left], .power)
        XCTAssertEqual(layout[.center], .rpm)
    }
}
