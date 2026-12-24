import XCTest
@testable import MX5Console

/// Replays the web dashboard's own results, recorded by ios/Tools/make-fixtures.cjs.
final class WebParityTests: XCTestCase {
    private typealias Object = [String: Any]
    private static let fixture: Object = {
        let url = Bundle(for: WebParityTests.self).url(forResource: "web-logic", withExtension: "json")!
        return try! JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! Object
    }()
    private var fixture: Object { Self.fixture }

    private func rows(_ value: Any?) -> [(args: [Any], result: Any)] {
        ((value as! Object)["rows"] as! [Object]).map { ($0["args"] as! [Any], $0["result"]!) }
    }
    private func number(_ value: Any?) -> Double { (value as! NSNumber).doubleValue }

    private func checkDrive(_ index: Int) {
        let web = (fixture["drives"] as! [Object])[index]
        let actions = web["actions"] as! [String: Object], samples = web["samples"] as! [Object]
        var drive = DriveSimulation(mode: DriveMode(rawValue: web["mode"] as! String)!), unit = SpeedUnit.mph, frame = 0
        var textChecks = 0
        for sample in samples {
            while frame < sample["frame"] as! Int {
                frame += 1
                if let action = actions[String(frame)] {
                    if action["blip"] != nil { drive.startBlip() }
                    if let u = action["unit"] as? String { unit = SpeedUnit(rawValue: u)! }
                    if let m = action["mode"] as? String { drive.select(DriveMode(rawValue: m)!) }
                }
                drive.step(0.016)
            }
            let at = "\(web["name"]!) frame \(frame)", r = drive.readings, w = sample["readings"] as! Object
            for (key, value) in ["speed": r.speed, "rpm": r.rpm, "gear": Double(r.gear), "cool": r.coolant, "intake": r.intake, "load": r.load, "thr": r.throttle,
                                 "gx": r.gx, "gy": r.gy, "g": r.g, "batt": r.volts, "mpg": r.mpg, "brake": r.brake, "fuel": r.fuel] {
                XCTAssertEqual(value, number(w[key]), accuracy: 1e-6, "\(at) \(key)")
            }
            XCTAssertEqual(r.clutch, w["clutch"] as? Bool, at)
            XCTAssertEqual(r.neutralConfirmed, w["neutralConfirmed"] as? Bool, at)
            for (key, value) in ["t": drive.time, "elapsed": drive.elapsed, "dist": drive.distance, "peak": drive.peakG, "tripMaxSpeed": drive.maxSpeed,
                                 "blips": Double(drive.blips), "modeEvents": Double(drive.modeEvents)] {
                XCTAssertEqual(value, number(sample[key]), accuracy: 1e-6, "\(at) \(key)")
            }
            let peakAt = sample["peakAt"] as! [Double]
            XCTAssertEqual(drive.peakAt.x, peakAt[0], accuracy: 1e-6, at)
            XCTAssertEqual(drive.peakAt.y, peakAt[1], accuracy: 1e-6, at)
            XCTAssertEqual(drive.shiftCue.rawValue, sample["shift"] as? String, at)
            XCTAssertEqual(drive.lamps.map(\.rawValue).joined(), sample["lights"] as? String, at)
            let logs = (sample["logs"] as! [[Any]]).map { l in
                Downshift(stamp: l[0] as! String, from: l[1] as! Int, to: l[2] as! Int, target: l[3] as! Int, actual: l[4] as! Int, delta: l[5] as! Int, score: l[6] as! Int)
            }
            XCTAssertEqual(drive.downshifts, logs, at)

            let texts = sample["texts"] as! [String: String]
            for (id, value) in shown(ReadingText(drive: drive.snapshot, unit: unit)) {
                // SVG draws runs of spaces as one.
                let expected = texts[id]?.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
                XCTAssertEqual(value, expected, "\(at) text \(id)")
                textChecks += 1
            }
        }
        XCTAssertEqual(samples.count, 108)
        XCTAssertGreaterThan(textChecks, 5000)
    }

    private func shown(_ x: ReadingText) -> [String: String] {
        ["speed-number": x.speed, "tach-number": x.rpm, "tach-gear": x.drive.gear, "tach-gear-caption": x.drive.gearCaption, "fuel-label": x.fuelLabel,
         "g-number": x.g, "g-peak": x.peakG, "coolant-number": x.coolant, "coolant-status": x.coolantStatus, "ignition": x.ignition,
         "load-number": x.load, "maf": x.airflow, "intake-number": x.intake, "afr": x.airFuel, "fuel-number": x.fuel, "fuel-range": x.range,
         "trip-distance": x.distance, "trip-unit": x.unit.distanceTitle, "trip-avg": x.averageSpeed, "trip-mpg": x.mpg, "trip-duration": x.duration,
         "battery-number": x.volts, "battery-status": x.batteryStatus, "brake-value": x.brake, "steer-value": x.steering, "yaw-value": x.yaw,
         "wheel-fl": x.wheels[0], "wheel-fr": x.wheels[1], "wheel-rl": x.wheels[2], "wheel-rr": x.wheels[3], "wheel-units": x.unit.rawValue,
         "strip-o2": x.oxygen, "strip-map": x.manifold, "strip-baro": x.barometer, "strip-lambda": x.lambda, "strip-oil": x.oil,
         "strip-speed": x.stripSpeed, "strip-rpm": x.stripRPM, "strip-cool": x.stripCoolant, "strip-intake": x.stripIntake, "strip-throttle": x.stripThrottle,
         "strip-gear": x.drive.gear, "strip-peak": x.stripPeak, "strip-mpg": x.stripMPG,
         "mini-trip-distance": x.distance, "mini-trip-unit": x.unit.distance, "mini-trip-max": x.maxSpeed, "mini-trip-average": x.averageSpeed, "mini-trip-mpg": x.mpg,
         "driving-rev-score": x.revMatch, "score-number": x.modeScore, "score-mode": x.modeTitle, "shift-number": x.shiftCount,
         "power-hp": x.horsepower, "power-torque": x.torque]
    }

    func testEcoDriveMatchesTheWebApp() { checkDrive(0) }
    func testCityDriveMatchesTheWebApp() { checkDrive(1) }
    func testPerformanceDriveWithModeChangesMatchesTheWebApp() { checkDrive(2) }

    func testRunsAndGearPlansMatch() {
        for mode in DriveMode.allCases {
            let run = DemoRun.run(for: mode)
            XCTAssertEqual(run.gears.map(String.init).joined(), (fixture["gearPlans"] as! [String: String])[mode.rawValue])
            for (i, speed) in (fixture["speeds"] as! [String: [Double]])[mode.rawValue]!.enumerated() {
                XCTAssertEqual(run.speed(at: Double(i) / 2), speed, accuracy: 1e-9)
            }
        }
    }

    func testPowerWarningsAndClockMatch() {
        for (args, result) in rows(fixture["power"]) {
            let mine = DemoPower(rpm: number(args[0]), throttle: number(args[1])), web = result as! Object
            if web["hp"] is NSNull { XCTAssertNil(mine, "\(args)"); continue }
            XCTAssertEqual(mine!.hp, number(web["hp"]), accuracy: 1e-9)
            XCTAssertEqual(mine!.torque, number(web["torque"]), accuracy: 1e-9)
        }
        for (args, result) in rows(fixture["warnings"]) {
            let mine = DriveWarning(coolant: number(args[0]), volts: number(args[1])), web = result as? Object
            XCTAssertEqual(mine.map { [$0.label, $0.short, $0.value, $0.unit] }, web.map { w in ["label", "short", "value", "unit"].map { w[$0] as! String } }, "\(args)")
        }
        for (args, result) in rows(fixture["clocks"]) {
            XCTAssertEqual(ReadingText.clock(number(args[0]), hours: args[1] as! Bool), result as? String)
        }
    }

    func testNeedlesMatch() {
        let feels = ["tach-hand": Needle.tach, "speed-hand": Needle.speed, "load-hand": Needle.load]
        for web in fixture["needles"] as! [Object] {
            let feel = feels[web["id"] as! String]!
            var needle = Needle(angle: feel.rest)
            for (i, state) in (web["path"] as! [[Double]]).enumerated() {
                needle.step(to: i < 45 ? 40 : -60, dt: i % 7 != 0 ? 0.016 : 0.05, feel: feel)
                XCTAssertEqual(needle.angle, state[0], accuracy: 1e-6)
                XCTAssertEqual(needle.velocity, state[1], accuracy: 1e-6)
            }
        }
    }

    func testLayoutsMatch() {
        for web in fixture["layouts"] as! [Object] {
            let layout = GaugeLayout(savedSlots: web["input"] as? [String: String], savedDecks: ["left": ["speed", "speed", "bogus", "fuel"]])
            XCTAssertEqual(layout.savedSlots, web["layout"] as? [String: String])
            XCTAssertEqual(layout.savedDecks, web["decks"] as? [String: [String]])
            var changed = layout
            changed.swap(.left, .miniRight)
            XCTAssertEqual(changed.savedSlots, web["swapped"] as? [String: String])
            XCTAssertEqual(changed.savedDecks, web["swappedDecks"] as? [String: [String]])
            changed = layout; changed.place(.coolant, in: .right)
            XCTAssertEqual(changed.savedSlots, web["placed"] as? [String: String])
            XCTAssertTrue(changed.deck(.right).contains(.coolant))
            changed = layout; changed.turn(.left, by: 1)
            XCTAssertEqual(changed.savedSlots, web["next"] as? [String: String])
            changed = layout; changed.turn(.left, by: -1)
            XCTAssertEqual(changed.savedSlots, web["previous"] as? [String: String])
        }
        XCTAssertEqual(GaugeLayout(savedSlots: nil, savedDecks: nil), .standard)
    }

    func testGesturesMatch() {
        let web = fixture["gestures"] as! Object
        for (a, result) in rows(web["swipe"]) { XCTAssertEqual(GaugeGesture.swipe(dx: number(a[0]), dy: number(a[1])), Int(number(result)), "\(a)") }
        for (a, result) in rows(web["hold"]) { XCTAssertEqual(GaugeGesture.isHold(dx: number(a[0]), dy: number(a[1]), milliseconds: number(a[2])), result as? Bool, "\(a)") }
        for (a, result) in rows(web["tap"]) { XCTAssertEqual(GaugeGesture.isTap(dx: number(a[0]), dy: number(a[1])), result as? Bool, "\(a)") }
        for (a, result) in rows(web["window"]) { XCTAssertEqual(GaugeGesture.windowSwipe(dx: number(a[0]), dy: number(a[1]), milliseconds: number(a[2])), Int(number(result)), "\(a)") }
    }

    func testDialRollMatches() {
        let web = fixture["roll"] as! Object
        for (a, result) in rows(web["angle"]) { XCTAssertEqual(DialRoll.angle(along: number(a[0]), size: number(a[1])), number(result), accuracy: 1e-9) }
        for (a, result) in rows(web["rest"]) { XCTAssertEqual(DialRoll.rest(angle: number(a[0]), velocity: number(a[1])), number(result), "\(a)") }
        var roll = DialRoll(slot: .left, direction: 1, from: .speed, to: .coolant, size: 90)
        for (step, expected) in zip(fixture["rollSteps"] as! [[Any]], web["path"] as! [[Any]]) {
            if step[1] as! Bool { roll.settle(on: number(step[0])) } else { roll.drag(along: number(step[0])) }
            roll.step(number(step[2]) / 1000)
            XCTAssertEqual(roll.angle, number(expected[0]), accuracy: 1e-6)
            XCTAssertEqual(roll.velocity, number(expected[1]), accuracy: 1e-5)
        }
    }

    func testSunMatches() {
        let web = fixture["sun"] as! Object
        for (a, result) in rows(web["positions"]) {
            let sun = SunPosition(date: Date(timeIntervalSince1970: number(a[0]) / 1000), latitude: number(a[1]), longitude: number(a[2])), expected = result as! [Any]
            XCTAssertEqual(sun.azimuth, number(expected[0]), accuracy: 1e-6)
            XCTAssertEqual(sun.elevation, number(expected[1]), accuracy: 1e-6)
        }
        for (mode, headings) in web["routes"] as! [String: [Any]] {
            for (i, heading) in headings.enumerated() { XCTAssertEqual(RouteHeading.route(for: DriveMode(rawValue: mode)!).heading(at: Double(i) * 2), number(heading), accuracy: 1e-6) }
        }
    }

    /// The same phone, turned and tipped the same way at the same moment, lights the glass the same.
    func testLightOnTheGlassMatches() {
        for run in (fixture["sun"] as! Object)["runs"] as! [Object] {
            let name = run["name"] as! String, path = run["path"] as! [[Any]]
            var light = SunLight(), time = 12.0, now = 1.0, row = 0
            for hold in run["holds"] as! [[Any]] {
                let axes = (hold[0] as? [String: [NSNumber]]).map { a in ScreenAxes(right: a["right"]!.map(\.doubleValue), up: a["up"]!.map(\.doubleValue), out: a["out"]!.map(\.doubleValue)) }
                let sky = SunLight.Sky(date: Date(timeIntervalSince1970: number(run["ms"]) / 1000), latitude: number(run["lat"]), longitude: number(run["lon"]), axes: axes)
                for i in 0..<Int(number(hold[1])) {
                    now += 0.016
                    time += 0.016
                    light.step(0.016, now: now, sky: sky, routeHeading: RouteHeading.city.heading(at: time))
                    guard i % 8 == 7 else { continue }
                    let s = light.motion.state, mine = [time, light.heading, light.bearing, light.elevation, s.angle, s.x, s.y, s.fade, s.power]
                    for (a, b) in zip(mine, path[row]) { XCTAssertEqual(a, number(b), accuracy: 1e-5, "\(name) \(row)") }
                    row += 1
                }
            }
            XCTAssertEqual(row, path.count)
        }
    }

    func testEnlargingMatches() {
        let web = fixture["detail"] as! Object
        for (a, result) in rows(web["place"]) {
            let centre = DialDetail.centre(for: CGPoint(x: number(a[0]), y: number(a[1]))), expected = result as! [Any]
            XCTAssertEqual(centre.x, number(expected[0]), accuracy: 1e-9)
            XCTAssertEqual(centre.y, number(expected[1]), accuracy: 1e-9)
        }
        for (a, result) in rows(web["spring"]) { XCTAssertEqual(DialDetail.spring(number(a[0]), damping: number(a[1]), frequency: number(a[2])), number(result), accuracy: 1e-9) }
    }

    func testRoundingFollowsJavaScript() {
        XCTAssertEqual(WebMath.whole(-2.5), "-2")
        XCTAssertEqual(WebMath.fixed(0.5, 0), "1")
        XCTAssertEqual(WebMath.fixed(2.5, 0), "3")
        XCTAssertEqual(WebMath.fixed(1.005, 2), "1.00")
        XCTAssertEqual(WebMath.fixed(-0.3, 0), "-0")
        XCTAssertEqual(WebMath.fixed(-0.0, 1), "0.0")
    }
}
