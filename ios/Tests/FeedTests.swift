import XCTest
@testable import MX5Console

/// How readings reach the dials without making any one frame late.
@MainActor
final class FeedTests: XCTestCase {
    private let frame = 1.0 / 120

    func testDialsTakeTurns() {
        let model = DashboardModel(mode: .perf), feeds = model.feeds(.drive).all
        model.takesTurns = true
        for _ in 0..<600 { model.tick(frame) }
        var busiest = 0, last = feeds.map(\.shown), waited = Array(repeating: 0, count: feeds.count), longest = 0
        for _ in 0..<240 {
            model.tick(frame)
            let now = feeds.map(\.shown), changed = zip(now, last).map { $0 != $1 }
            busiest = max(busiest, changed.filter { $0 }.count)
            for i in feeds.indices { waited[i] = changed[i] ? 0 : waited[i] + 1; longest = max(longest, waited[i]) }
            last = now
        }
        XCTAssertLessThanOrEqual(busiest, 2, "too many dials drawn in one frame")
        // New readings come every sixth frame; a dial may take its turn a little later than the last time.
        XCTAssertLessThanOrEqual(longest, 8, "a dial was left behind")
    }

    func testNeedlesMoveEveryFrame() {
        let model = DashboardModel(mode: .perf), feeds = model.feeds(.drive).all
        model.takesTurns = true
        for _ in 0..<600 {
            model.tick(frame)
            XCTAssertTrue(feeds.allSatisfy { $0.tachAngle == model.tachAngle && $0.speedAngle == model.speedAngle })
        }
    }

    func testWindowsOutOfViewRest() {
        let model = DashboardModel(mode: .perf), hidden = model.feeds(.engine).all, before = hidden.map(\.shown)
        for _ in 0..<240 { model.tick(frame) }
        XCTAssertEqual(hidden.map(\.shown), before)
        model.stage.go(by: 1)
        for _ in 0..<12 { model.tick(frame) }
        XCTAssertTrue(hidden.allSatisfy { $0.shown == model.shown }, "a window coming into view must be up to date")
    }

    func testShiftLightsShineBrighterThanTheRest() throws {
        func gain(_ time: String, isPlaceKnown: Bool, now: Double = 8, most: Double = 8) throws -> Double {
            let model = DashboardModel(), date = try Date(time, strategy: .iso8601)
            model.sky = { SunLight.Sky(date: date, latitude: 40, longitude: -95, isPlaceKnown: isPlaceKnown) }
            model.brightestGain = { (now, most) }
            for _ in 0..<30 { model.tick(frame) }
            return model.lampGain
        }
        let noon = "2026-06-21T18:20:00Z", night = "2026-06-21T05:00:00Z"
        XCTAssertEqual(try gain(noon, isPlaceKnown: true), 4)
        XCTAssertEqual(try gain(noon, isPlaceKnown: false), 2) // it may be night where the car is
        XCTAssertEqual(try gain(night, isPlaceKnown: true), 2)
        // Never more than the screen can show, or the colours would turn white.
        XCTAssertEqual(try gain(noon, isPlaceKnown: true, now: 1.6), 1.5)
        // A screen that has not climbed yet needs asking.
        XCTAssertEqual(try gain(noon, isPlaceKnown: true, now: 1), 1.25)
        XCTAssertEqual(try gain(noon, isPlaceKnown: true, now: 1, most: 1), 1)
        XCTAssertEqual(DashboardModel().lampGain, 1)
    }

    func testBrushedMetalIsEvenOverall() throws {
        let grain = try XCTUnwrap(BrushedMetal.grain), data = try XCTUnwrap(grain.dataProvider?.data as Data?)
        XCTAssertEqual([grain.width, grain.height], [BrushedMetal.width, BrushedMetal.height])
        // Lighter and darker scratches balance, so the metal keeps the design's colour.
        var light = 0, dark = 0
        for i in stride(from: 0, to: data.count, by: 4) { if data[i] > 0 { light += Int(data[i + 3]) } else { dark += Int(data[i + 3]) } }
        XCTAssertEqual(Double(light) / Double(dark), 1, accuracy: 0.1)
    }
}
