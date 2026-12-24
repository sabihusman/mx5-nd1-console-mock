import XCTest
@testable import MX5Console

/// The car connection, tried against a pretend adapter. No Bluetooth and no car.
@MainActor
final class CarTests: XCTestCase {
    /// Delivers the pretend adapter's text in awkward pieces, as Bluetooth may.
    private final class Pipe: AdapterPipe {
        var onEvent: ((PipeEvent) -> Void)?
        var adapter = PretendAdapter(), isOpen = false
        var isSilent = false
        private var arriving = "", clock: () -> Double
        init(clock: @escaping () -> Double) { self.clock = clock }
        func open() { isOpen = true; onEvent?(.searching) }
        func close() { isOpen = false }
        func send(_ text: String) { if !isSilent { arriving += adapter.receive(text) } }
        func advance(_ seconds: Double) {
            arriving += adapter.advance(seconds)
            while !arriving.isEmpty {
                let piece = arriving.prefix(37)
                arriving.removeFirst(piece.count)
                onEvent?(.received(Data(piece.utf8), at: clock()))
            }
        }
    }

    private var clock = 0.0
    private var pipe: Pipe!
    private var car: CarLink!

    override func setUp() async throws {
        clock = 100
        pipe = Pipe { [unowned self] in clock }
        car = CarLink(now: { [unowned self] in clock }, pipe: { [unowned self] in pipe })
    }

    private func wait(_ seconds: Double) {
        for i in 0..<Int((seconds / 0.03).rounded(.up)) {
            clock += 0.03
            pipe.advance(0.03)
            if i % 8 == 7 { car.tick() }
        }
        car.tick()
    }
    private func connect() {
        car.connect()
        pipe.onEvent?(.connecting)
        pipe.onEvent?(.ready)
    }

    func testMessagesAreReadExactly() {
        XCTAssertEqual(CarMessage(line: "2022EE0196432000"), nil) // a digit is missing
        XCTAssertEqual(CarMessage(line: "2022EE0196432000000"), CarMessage(id: 0x202, data: [0x2E, 0xE0, 0x19, 0x64, 0x32, 0, 0, 0]))
        for bad in ["", "202", "20", "BUFFER FULL", "2022EE0196432000000 <RX ERROR", "2022EE019643200000000"] { XCTAssertNil(CarMessage(line: bad), bad) }
    }

    func testReadings() throws {
        var car = CarReadings()
        func take(_ id: Int, _ data: [UInt8]) { car.take(CarMessage(id: id, data: data)) }
        take(0x202, [0x2E, 0xE0, 0x19, 0x64, 0x32, 0, 0, 0])
        XCTAssertEqual(car.rpm, 3000)
        XCTAssertEqual(car.speed, 65)
        XCTAssertEqual(try XCTUnwrap(car.accelerator), 20, accuracy: 0.01)
        // At rest the brake reads about 153 on the 2020 car, and about 415 on a firm press.
        take(0x078, [0, 0, 0, 0, 0x99, 0, 0, 0])
        XCTAssertEqual(car.brake, 0)
        take(0x078, [0, 0, 0xFF, 0xE1, 0x9F, 0, 0, 0])
        XCTAssertEqual(try XCTUnwrap(car.brake), 66.24, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(car.yaw), -0.1, accuracy: 0.001)
        take(0x086, [0x3E, 0x1C, 0, 0, 0, 0, 0, 0])
        XCTAssertEqual(car.steering, 10)
        take(0x050, [0, 0, 0, 1, 0, 0, 0, 0])
        XCTAssertEqual(car.clutchSwitch, false)
        take(0x050, [0, 0, 0, 2, 0, 0, 0, 0])
        XCTAssertEqual(car.clutchSwitch, true)
        take(0x166, [187, 0, 0, 0, 0x0E, 0x64, 0, 0])
        XCTAssertEqual(car.clutchState, 187)
        XCTAssertEqual(try XCTUnwrap(car.barometer), 101.4, accuracy: 0.01)
        take(0x0FD, [0x63, 0, 4 << 1, 0, 0, 0, 30, 0])
        XCTAssertEqual(car.gear, 4)
        XCTAssertEqual(car.manifold, 30)
        take(0x0FD, [0x63, 0, 0, 0, 0, 0, 30, 0])
        XCTAssertNil(car.gear)
        for (ratio, gear) in [(5000, 1), (3000, 2), (2000, 3), (1500, 4), (1200, 5), (900, 6)] {
            take(0x165, [0, 0, 0, 0, 1 << 3, 0, UInt8(ratio >> 8), UInt8(ratio & 255)])
            XCTAssertEqual(car.ratioGear, gear)
        }
        XCTAssertEqual(car.isNeutral, false)
        take(0x215, [0x27, 0x10, 0x40, 0x74, 0x40, 0x74, 0x27, 0x10])
        XCTAssertEqual(car.wheels, [0, 65, 65, 0])
        take(0x420, [131, 0, 0, 0, 0, 0, 0, 0])
        take(0x4FA, [0, 0, 0, 0, 65, 0, 0, 0])
        XCTAssertEqual(car.coolant, 91)
        XCTAssertEqual(car.intake, 25)
        // Short or unknown messages change nothing.
        let before = car
        take(0x202, [0xFF, 0xFF])
        take(0x40A, [1, 2, 3, 4, 5, 6, 7, 8])
        XCTAssertEqual(car, before)
    }

    func testConnectsListensAndKeepsUp() {
        connect()
        XCTAssertEqual(car.status, .settingUp)
        wait(25)
        XCTAssertEqual(car.status, .listening)
        XCTAssertEqual(car.shown.speed, 65)
        XCTAssertEqual(car.shown.gear, 3)
        XCTAssertEqual(car.check.verdict, .good)
        XCTAssertEqual(car.check.rate(.engine), 100, accuracy: 2)
        XCTAssertEqual(car.check.damaged, 0)
        for signal in CarSignal.allCases { XCTAssertNotNil(car.check.counts[signal], signal.name) }
        XCTAssertTrue(car.report.contains("Keeping up"))
    }

    /// The app must never send the car anything: only these commands are allowed, and the VIN is never let through.
    func testOnlyListens() {
        connect()
        wait(3)
        XCTAssertEqual(pipe.adapter.log, AdapterSession.setup + ["STM"])
        XCTAssertTrue(pipe.adapter.log.contains("STCMM 0"))
        let harmless = ["ATZ", "ATE0", "ATL0", "ATS0", "ATH1", "STP 31", "STCMM 0", "ATCF 000", "ATCM 000", "STFAC", "STM"]
        XCTAssertTrue(pipe.adapter.log.allSatisfy { harmless.contains($0) || $0.hasPrefix("STFPA ") })
        XCTAssertFalse(pipe.adapter.log.contains { $0.contains("40A") })
    }

    func testSlowBluetoothIsReportedAndRecovers() {
        pipe.adapter.capacity = 6000
        connect()
        wait(30)
        XCTAssertEqual(car.status, .listening)
        XCTAssertGreaterThan(car.check.overflows, 1)
        XCTAssertEqual(car.check.verdict, .struggling)
        XCTAssertTrue(pipe.adapter.isMonitoring)
    }

    func testSilentCar() {
        pipe.adapter.carIsOn = false
        connect()
        wait(5)
        XCTAssertEqual(car.status, .listening)
        XCTAssertTrue(car.isQuiet)
        pipe.adapter.carIsOn = true
        wait(1)
        XCTAssertFalse(car.isQuiet)
    }

    func testDisconnectingStopsTheAdapterFirst() {
        connect()
        wait(3)
        XCTAssertTrue(pipe.adapter.isMonitoring)
        car.disconnect()
        XCTAssertFalse(car.isOn)
        XCTAssertFalse(pipe.adapter.isMonitoring)
        XCTAssertTrue(pipe.isOpen) // until it confirms
        wait(0.1)
        XCTAssertFalse(pipe.isOpen)
        // One left listening, by a crash say, is stopped and set up again.
        _ = pipe.adapter.receive("STM\r")
        connect()
        wait(3)
        XCTAssertEqual(car.status, .listening)
    }

    func testLosingTheAdapterStartsAgain() {
        connect()
        wait(3)
        pipe.onEvent?(.lost)
        XCTAssertEqual(car.status, .searching)
        pipe.onEvent?(.ready)
        wait(3)
        XCTAssertEqual(car.status, .listening)
    }

    func testProblemsAreExplained() {
        pipe.adapter.refuses = ["STP 31"]
        connect()
        wait(5)
        XCTAssertEqual(car.status, .failed("The adapter did not accept STP 31."))
        car.disconnect()
        XCTAssertFalse(pipe.isOpen)
        pipe.isSilent = true
        connect()
        wait(20)
        XCTAssertEqual(car.status, .failed("The adapter stopped answering."))
        car.disconnect()
        car.connect()
        for (event, status) in [(PipeEvent.bluetoothOff, CarLink.Status.bluetoothOff), (.notAllowed, .notAllowed), (.notPaired, .notPaired)] {
            pipe.onEvent?(event)
            XCTAssertEqual(car.status, status)
        }
    }

    // MARK: The gauges

    private let defaults = UserDefaults(suiteName: "MX5CarTests")!

    /// The dashboard on the pretend drive, with its clock and frames running together.
    private func drive() -> DashboardModel {
        defaults.removePersistentDomain(forName: "MX5CarTests")
        addTeardownBlock { [defaults] in defaults.removePersistentDomain(forName: "MX5CarTests") }
        pipe.adapter = PretendAdapter(isDriving: true)
        let model = DashboardModel(defaults: defaults, car: car)
        model.source = .car
        pipe.onEvent?(.ready)
        return model
    }
    /// Moves on until the pretend drive reaches a moment in its minute.
    private func run(_ model: DashboardModel, to time: Double) {
        while pipe.adapter.clock < time { wait(0.03); model.tick(0.03) }
    }

    func testGaugesFollowTheCar() throws {
        let model = drive()
        XCTAssertTrue(model.isMissingCar)
        XCTAssertEqual([model.text.speed, model.text.rpm, model.text.coolant, model.text.volts, model.text.load], Array(repeating: "—", count: 5))
        XCTAssertEqual(model.tachAngle, Needle.tach.rest)
        run(model, to: 3)
        XCTAssertFalse(model.isMissingCar)
        XCTAssertEqual([model.text.speed, model.text.rpm, model.shown.gear, model.text.coolant, model.text.intake], ["0", "850", "N", "91", "25"])
        run(model, to: 5)
        XCTAssertEqual([model.shown.gear, model.shown.gearCaption], ["—", "SHIFTING"])
        // Steady in fourth at 45 mph.
        run(model, to: 30)
        XCTAssertEqual([model.text.speed, model.shown.gear, model.shown.gearCaption], ["45", "4", "GEAR"])
        let rpm = PretendCar(at: 30).rpm
        XCTAssertEqual(try XCTUnwrap(model.shown.rpm), rpm, accuracy: 1)
        XCTAssertEqual(model.tachAngle, -136 + rpm / 8000 * 272, accuracy: 0.5)
        XCTAssertEqual(model.speedAngle, -132 + 45.0 / 160 * 264, accuracy: 0.5)
        XCTAssertEqual(try XCTUnwrap(model.shown.chassis.wheels[0]), 45, accuracy: 0.05)
        XCTAssertEqual(try XCTUnwrap(model.shown.maxSpeed), 45, accuracy: 0.05)
        // 6 s averaging 10 mph, 5 at 26.5, 6 at 39 and 7 at 45.
        XCTAssertEqual(model.shown.distance, (60 + 132.5 + 234 + 315) / 3600, accuracy: 0.001)
        // What the car does not send stays a dash and is never made up.
        XCTAssertEqual([model.text.load, model.text.volts, model.text.mpg, model.text.horsepower, model.text.torque, model.text.range, model.text.oil, model.text.g], Array(repeating: "—", count: 8))
        XCTAssertEqual(model.loadAngle, Needle.load.rest)
        XCTAssertNil(model.warning)
        XCTAssertEqual(model.shown.source, .car)
    }

    func testDownshiftsAreGraded() {
        let model = drive()
        run(model, to: 34)
        XCTAssertEqual(model.shown.downshifts, []) // upshifts are not graded
        XCTAssertEqual(model.text.modeScore, "—")
        run(model, to: 35.4)
        // The mark shows the revs for the gear below.
        XCTAssertEqual(Double(model.shown.blipTarget ?? 0), Gearing.revsPerMph(3) * PretendCar.trim * PretendCar(at: 35.4).mph, accuracy: 25)
        run(model, to: 38)
        XCTAssertNil(model.shown.blipTarget)
        XCTAssertEqual(model.shown.gear, "3")
        run(model, to: 50)
        let shifts = model.shown.downshifts
        XCTAssertEqual(shifts.map(\.from), [3, 4])
        XCTAssertEqual(shifts.map(\.to), [2, 3])
        // The best revs, against what the gear needs once the clutch is up; the car slows a little in between.
        for (shift, start) in [(shifts[1], 35.0), (shifts[0], 41)] {
            let peak = PretendCar(at: start + 0.56).rpm, needed = Gearing.revsPerMph(shift.to) * PretendCar.trim * PretendCar(at: start + 0.8).mph
            XCTAssertEqual(Double(shift.delta), peak - needed, accuracy: 12)
        }
        XCTAssertTrue(shifts[1].isMatched)
        XCTAssertFalse(shifts[0].isMatched)
        XCTAssertEqual([model.shown.shiftCount, model.shown.modeEvents], [2, 2])
        XCTAssertEqual(model.text.scoreTitle, "REV MATCH")
        XCTAssertEqual(model.notice, nil)
        model.select(.perf)
        XCTAssertEqual(model.shown.modeEvents, 0)
        XCTAssertEqual(model.shown.downshifts.count, 2)
        model.startTrip()
        XCTAssertEqual(model.shown.distance, 0)
        XCTAssertEqual(model.shown.downshifts, [])
    }

    /// Without a blip the wheels drag the engine up to speed. That must not pass for a match.
    func testDraggingTheEngineUpIsNotAMatch() throws {
        var drive = CarDrive(), shift: Downshift?
        func car(_ rpm: Double, clutch: Bool) -> CarReadings { var c = CarReadings(); (c.rpm, c.speed, c.accelerator, c.clutchSwitch) = (rpm, 40 * 1.609344, 0, clutch); return c }
        let fourth = Gearing.revsPerMph(4) * 40, third = Gearing.revsPerMph(3) * 40
        for i in 0..<400 {
            let t = Double(i) / 100
            let rpm = t < 2 ? fourth : t < 2.5 ? fourth - 300 : t < 2.7 ? fourth - 300 + (third - fourth + 300) * (t - 2.5) / 0.2 : third
            if let graded = drive.take(car(rpm, clutch: t >= 2 && t < 2.7), at: t) { shift = graded }
        }
        let graded = try XCTUnwrap(shift)
        XCTAssertEqual([graded.from, graded.to], [4, 3])
        XCTAssertEqual(graded.verdict, "Short blip")
        XCTAssertLessThan(graded.delta, -300)
    }

    func testReverseIsNotFirst() {
        for (i, ratio) in Gearing.ratios.enumerated() {
            for off in [0.96, 1, 1.04] { XCTAssertEqual(Gearing.gear(revsPerMph: Gearing.revsPerMph(i + 1) * off), i + 1, "\(ratio) \(off)") }
        }
        XCTAssertNil(Gearing.gear(revsPerMph: Gearing.revsPerMph(1) * 4.696 / 5.087))
        // Between gears there is no answer rather than a guess.
        XCTAssertNil(Gearing.gear(revsPerMph: (Gearing.revsPerMph(2) + Gearing.revsPerMph(3)) / 2))
    }

    func testLostReadingsTurnIntoDashes() {
        let model = drive()
        run(model, to: 30)
        pipe.adapter.carIsOn = false
        run(model, to: 30.6)
        XCTAssertEqual(model.text.speed, "45") // a short gap does not flicker
        run(model, to: 33)
        XCTAssertEqual([model.text.speed, model.text.rpm, model.shown.gear, model.text.steering, model.text.wheels[0]], Array(repeating: "—", count: 5))
        XCTAssertTrue(model.isMissingCar)
        XCTAssertEqual(model.tachAngle, Needle.tach.rest, accuracy: 0.5)
        XCTAssertEqual(model.text.coolant, "91") // slow readings are given longer
        run(model, to: 37)
        XCTAssertEqual(model.text.coolant, "—")
        XCTAssertEqual(model.car.waitingText, "The car is silent. Is the ignition on?")
        let distance = model.shown.distance
        pipe.adapter.carIsOn = true
        run(model, to: 38)
        XCTAssertFalse(model.isMissingCar)
        XCTAssertEqual(model.shown.distance, distance, accuracy: 0.02) // the gap is not guessed at
    }

    func testChoosingBetweenDemoAndCar() {
        let model = drive()
        XCTAssertTrue(car.isOn)
        run(model, to: 8)
        XCTAssertEqual(DashboardModel(defaults: defaults).source, .car) // remembered
        model.source = .demo
        XCTAssertFalse(car.isOn)
        XCTAssertEqual(model.shown.source, .demo)
        XCTAssertEqual(model.text.volts, "14.2")
        model.source = .car
        XCTAssertTrue(car.isOn)
        XCTAssertEqual(model.text.speed, "—") // nothing is left of the last connection
        XCTAssertEqual(model.shown.distance, 0)
        // Leaving the app lets go of the adapter; coming back connects again and keeps the trip.
        pipe.onEvent?(.ready)
        run(model, to: 25)
        car.disconnect()
        wait(0.1)
        XCTAssertFalse(pipe.isOpen)
        model.start()
        model.stop()
        XCTAssertTrue(car.isOn)
        XCTAssertGreaterThan(model.shown.distance, 0.05)
    }

    /// The dot moves the way the car speeds up: up for acceleration, down for braking, right in a right-hand bend.
    func testPhoneSensorsDriveTheGDial() throws {
        // Speeding up at 0.5 g: iOS reports the push into the seat, out of the glass towards the driver.
        for lean in [0.0, 25, 90] {
            let a = lean * .pi / 180
            func screen(_ right: Double, _ up: Double, _ back: Double) -> [Double] { [right, up * cos(a) + back * sin(a), back * cos(a) - up * sin(a)] }
            let gravity = screen(0, -1, 0)
            let speeding = try XCTUnwrap(CarPush(felt: screen(0, 0, 0.5), gravity: gravity))
            XCTAssertEqual(speeding.forward, 0.5, accuracy: 1e-9, "\(lean)")
            XCTAssertEqual(speeding.right, 0, accuracy: 1e-9)
            let turning = try XCTUnwrap(CarPush(felt: screen(-0.3, 0.2, 0), gravity: gravity)) // with a bump, which is ignored
            XCTAssertEqual(turning.right, 0.3, accuracy: 1e-9)
            XCTAssertEqual(turning.forward, 0, accuracy: 1e-9)
        }
        let model = drive()
        XCTAssertNil(model.shown.g)
        model.push = { CarPush(right: 0.3, forward: 0.4) }
        run(model, to: 3)
        XCTAssertEqual(model.text.g, "0.50 G")
        XCTAssertEqual(model.text.peakG, "—") // parked
        run(model, to: 20)
        XCTAssertEqual(model.text.peakG, "0.50")
    }
}
