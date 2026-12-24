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

    func testLeavingTheAppLetsGoAndComingBackConnects() {
        car.pause()
        car.resume()
        XCTAssertFalse(car.isOn)
        connect()
        wait(3)
        car.pause()
        wait(0.1)
        XCTAssertFalse(pipe.isOpen)
        car.resume()
        XCTAssertTrue(car.isOn)
        XCTAssertTrue(pipe.isOpen)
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
}
