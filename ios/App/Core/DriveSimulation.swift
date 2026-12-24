import Foundation

/// The web dashboard's simulated drive: same inputs, same readings. Nothing here comes from a car.
struct DriveSimulation {
    private(set) var time = 12.0        // position in the 78-second loop
    private(set) var elapsed = 0.0
    private(set) var distance = 18.4    // miles
    private(set) var maxSpeed = 72.0
    private(set) var peakG = 0.52
    private(set) var peakAt = (x: 0.36, y: -0.375)
    private(set) var blips = 0
    private(set) var modeEvents = 3
    private(set) var mode: DriveMode
    private(set) var readings = Readings()
    private(set) var downshifts = [
        Downshift(stamp: "12:42", from: 4, to: 3, target: 3810, actual: 3790, delta: -20, score: 100),
        Downshift(stamp: "11:56", from: 3, to: 2, target: 4220, actual: 4055, delta: -165, score: 86),
        Downshift(stamp: "10:31", from: 4, to: 3, target: 3560, actual: 3595, delta: 35, score: 99),
    ]

    private struct Blip { let from, to, target, delta: Int; let base, start: Double }
    private var blip: Blip?
    private var heldGear: (gear: Int, until: Double)?
    private var profileGear: Int?
    private var autoShift: (from: Int, to: Int, start: Double)?
    private var gearPendingUntil = 0.0
    private var wasClutch = false

    /// For checking how warnings look: the simulated drive itself never gets hot or low on charge.
    enum WarningSample: String { case coolant, voltage }
    var warningSample: WarningSample?

    static let averageSpeed = 38.0

    init(mode: DriveMode = .city) {
        self.mode = mode
        compute()
    }

    /// Advances the drive. Long gaps, such as returning from the background, count as one short frame.
    mutating func step(_ seconds: Double) {
        let dt = min(seconds, 0.06)
        time = (time + dt).truncatingRemainder(dividingBy: DemoRun.length)
        elapsed += dt
        distance += readings.speed * dt / 3600
        compute()
    }

    /// Changing mode restarts the loop with that mode's own run.
    mutating func select(_ next: DriveMode) {
        guard next != mode else { return }
        mode = next
        modeEvents = 0
        time = 0
        blip = nil
        profileGear = nil
        autoShift = nil
        heldGear = nil
        gearPendingUntil = 0
        wasClutch = false
        compute()
    }

    enum BlipResult: Equatable { case started, busy, needsMovement, wouldOverRev }

    /// Simulates a rev-matched downshift from the current gear.
    @discardableResult
    mutating func startBlip() -> BlipResult {
        guard blip == nil else { return .busy }
        compute()
        guard readings.gear >= 2 else { return .needsMovement }
        let from = readings.gear, target = Int(WebMath.round(readings.speed / DemoRun.gearTop[from - 1] * 6800))
        guard target <= 6800 else { return .wouldOverRev }
        blip = Blip(from: from, to: from - 1, target: target, delta: [-20, -155, 210, 15][blips % 4], base: readings.rpm, start: elapsed)
        return .started
    }

    var isBlipping: Bool { blip != nil }
    /// The revs a simulated downshift is aiming for, while one is under way.
    var blipTarget: Int? { blip?.target }
    /// "—" while the clutch is in or the gear is still being worked out.
    var gearLabel: String {
        if readings.clutch { return "—" }
        if readings.neutralConfirmed { return "N" }
        if elapsed < gearPendingUntil { return "—" }
        return readings.gear > 0 ? String(readings.gear) : "—"
    }
    var shiftCue: ShiftCue {
        let r = readings
        return ShiftCue(rpm: r.rpm, gear: r.gear, isPulling: !r.clutch && gearLabel != "—" && !r.neutralConfirmed && r.speed > 1 && r.throttle > 5 && r.brake <= 5, mode: mode)
    }
    var lamps: [ShiftCue.Lamp] { shiftCue.lamps(rpm: readings.rpm, mode: mode) }

    /// What the gauges show of it.
    var snapshot: DriveSnapshot {
        let r = readings, gear = gearLabel
        return DriveSnapshot(
            mode: mode, speed: r.speed, rpm: r.rpm, throttle: r.throttle, coolant: r.coolant, intake: r.intake, fuel: r.fuel,
            load: r.load, volts: r.volts, mpg: r.mpg, clutch: r.clutch,
            gear: gear, gearCaption: r.clutch ? "SHIFTING" : gear == "—" ? "CALCULATING" : "GEAR",
            gx: r.gx, gy: r.gy, peakG: peakG, peakAt: CGPoint(x: peakAt.x, y: peakAt.y), chassis: Dynamics(r, clock: time),
            distance: distance, elapsed: 1722 + elapsed, averageSpeed: Self.averageSpeed, maxSpeed: maxSpeed,
            shiftCue: shiftCue, blipTarget: blipTarget, downshifts: downshifts, shiftCount: 8 + blips, modeEvents: modeEvents,
            modeScore: Downshift.modeScore(downshifts, mode: mode),
            illustration: .init(ignition: 10 + r.throttle * 0.08, airflow: r.rpm * r.load / 7800, airFuel: r.throttle > 75 ? 12.8 : 14.7, range: r.fuel * 3.09, power: DemoPower(rpm: r.rpm, throttle: r.throttle)))
    }

    private mutating func compute() {
        let run = DemoRun.run(for: mode), t = time
        let speed = run.speed(at: t)
        let dv = (run.speed(at: min(78, t + 0.08)) - run.speed(at: max(0, t - 0.08))) / 0.16
        var gear = run.gear(at: t)
        if let held = heldGear, elapsed < held.until, DemoRun.rpm(speed: speed, gear: held.gear) < 6600 { gear = held.gear } else { heldGear = nil }

        func revs(_ gear: Int) -> Double { max(850, DemoRun.rpm(speed: speed, gear: gear)) }
        var rpm = gear > 0 ? revs(gear) : 850
        var throttle = speed < 1 ? 0 : WebMath.clamp(20 + dv * 9 + sin(t) * 3, 0, 96)
        var brake = WebMath.clamp(-dv * 6, 0, 65)
        var clutch = false

        // Automatic shifts in the run also show a pedal-down interval.
        if let last = profileGear, last != gear, last > 0, gear > 0, blip == nil { autoShift = (last, gear, elapsed) }
        profileGear = gear
        if let shift = autoShift, blip == nil {
            let f = WebMath.clamp((elapsed - shift.start) / 0.82, 0, 1)
            if f < 1 {
                clutch = f < 0.72
                let start = revs(shift.from), end = revs(shift.to), u = WebMath.clamp(f / 0.8, 0, 1)
                rpm = start + (end - start) * u * u * (3 - 2 * u)
                gear = f < 0.5 ? shift.from : shift.to
            } else { autoShift = nil }
        }
        if let b = blip {
            autoShift = nil
            let f = WebMath.clamp((elapsed - b.start) / 1.05, 0, 1)
            gear = b.from
            clutch = f < 0.82
            rpm = b.base + (Double(b.target + b.delta) - b.base) * sin(min(1, f / 0.62) * .pi / 2)
            throttle = f < 0.65 ? 18 + 48 * sin(f / 0.65 * .pi) : 10
            brake = 14
            if f >= 1 {
                gear = b.to
                finish(b)
                blip = nil
            }
        }

        maxSpeed = max(maxSpeed, speed)
        let gx = sin(t * 0.39) * 0.32 * min(1, speed / 35), gy = WebMath.clamp(dv * 0.0456, -0.65, 0.65), g = hypot(gx, gy)
        readings = Readings(
            speed: speed, rpm: rpm, gear: gear,
            coolant: 91 + sin(t * 0.13) * 2, intake: 25 + sin(t * 0.09) * 3,
            load: WebMath.clamp(14 + throttle * 0.77, 12, 96), throttle: throttle,
            gx: gx, gy: gy, g: g,
            volts: 14.18 + sin(t * 0.7) * 0.07, mpg: 31.2 + sin(t * 0.07) * 0.4,
            brake: brake, fuel: 68 - (distance - 18.4) * 0.2,
            clutch: clutch, neutralConfirmed: gear == 0 && speed < 1 && !clutch)
        switch warningSample {
        case .coolant: readings.coolant = 112 + sin(t * 0.4)
        case .voltage: readings.volts = 11.6 + sin(t * 0.5) * 0.05
        case nil: break
        }
        if clutch || wasClutch { gearPendingUntil = elapsed + 0.45 }
        wasClutch = clutch
        if g > peakG { peakG = g; peakAt = (gx, gy) }
    }

    private mutating func finish(_ b: Blip) {
        heldGear = (b.to, elapsed + 3)
        profileGear = b.to
        autoShift = nil
        downshifts.insert(Downshift(stamp: ReadingText.clock(elapsed), from: b.from, to: b.to, target: b.target, actual: b.target + b.delta, delta: b.delta, score: Downshift.grade(delta: b.delta)), at: 0)
        downshifts = Array(downshifts.prefix(10))
        blips += 1
        modeEvents += 1
    }
}
