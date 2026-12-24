import Foundation

/// The 2016 six-speed car's gearing, from published specifications. The web design's own figures are mock values and do not match it.
enum Gearing {
    static let ratios = [5.087, 2.991, 2.035, 1.594, 1.286, 1.0], finalDrive = 2.866
    /// Metres per turn of a 205/45R17 tyre that carries the car, so a little less than its circumference. An estimate.
    static let tyre = 1.88

    /// Engine revs a minute for each mile an hour.
    static func revsPerMph(_ gear: Int) -> Double { ratios[gear - 1] * finalDrive * 1609.344 / 60 / tyre }

    /// The gear the revs fit, if any. Neighbouring gears are at least 22 percent apart, but reverse is only 8 percent from first.
    static func gear(revsPerMph: Double) -> Int? {
        (1...6).first { abs(revsPerMph / Self.revsPerMph($0) - 1) <= ($0 == 1 ? 0.05 : 0.08) }
    }
}

/// Follows the car from message to message: which gear it is in, the trip so far, and how well each downshift matched the revs.
/// Its rules have only been tried on a made-up drive.
struct CarDrive {
    private(set) var distance = 0.0     // miles
    private(set) var elapsed = 0.0      // seconds with readings; gaps are not guessed at
    private(set) var maxSpeed: Double?
    private(set) var peak: CarPush?
    private(set) var gear: Int?
    private(set) var downshifts: [Downshift] = []
    private(set) var shiftCount = 0
    private(set) var modeEvents = 0
    /// How this car's revs for its speed compare with the published gearing: tyre wear and the speed signal shift both a little.
    private(set) var trim = 1.0

    private var last: Double?
    private var isClutchIn = false
    private var likely: (gear: Int, since: Double)?
    private var gearSince = 0.0, lostSince: Double?

    /// A shift being followed, from pressing the clutch until the next gear is certain.
    private struct Shift {
        let from: Int
        var lowest: Double, speed: Double
        var blip: Double?, throttleAt: Double?, released: Double?
    }
    private var shift: Shift?

    static let redline = 6800.0
    private static let milesPerKm = 1 / 1.609344

    /// The clutch switch, or the clutch position until the first test shows which of the two this car has.
    static func isClutchIn(_ car: CarReadings) -> Bool? {
        guard car.clutchSwitch != nil || car.clutchState != nil else { return nil }
        return car.clutchSwitch == true || (car.clutchState ?? 0) >= 100
    }

    /// Values outside what the car can do mean "no reading".
    static func rpm(_ car: CarReadings) -> Double? { car.rpm.flatMap { $0 <= 9000 ? $0 : nil } }
    static func mph(_ car: CarReadings) -> Double? { car.speed.flatMap { $0 <= 320 ? $0 * milesPerKm : nil } }

    mutating func modeChanged() { modeEvents = 0 }

    /// Call with each engine message, about 100 times a second. Returns a downshift once it has been graded.
    mutating func take(_ car: CarReadings, at now: Double) -> Downshift? {
        let dt = last.map { now - $0 } ?? 0
        last = now
        guard let rpm = Self.rpm(car), let mph = Self.mph(car), dt >= 0, dt < 1 else {
            (likely, gear, shift) = (nil, nil, nil)
            return nil
        }
        elapsed += dt
        distance += mph * dt / 3600
        maxSpeed = max(maxSpeed ?? 0, mph)

        let wasClutchIn = isClutchIn, clutch = Self.isClutchIn(car)
        isClutchIn = clutch == true
        if isClutchIn, !wasClutchIn {
            // Pressing again before the gear is certain, as in double-declutching, is not graded.
            shift = gear.flatMap { $0 >= 2 && mph > 5 ? Shift(from: $0, lowest: rpm, speed: mph) : nil }
            (likely, gear) = (nil, nil)
        }
        if isClutchIn {
            follow(rpm, mph, throttle: car.accelerator ?? 0, at: now)
            return nil
        }
        if wasClutchIn { shift?.released = now }
        findGear(rpm, mph, at: now)
        if gear != nil, clutch == false, now - gearSince > 1, mph > 15 {
            trim = WebMath.clamp(trim + (rpm / mph / Gearing.revsPerMph(gear!) - trim) * min(1, dt), 0.93, 1.07)
        }
        return grade(at: now)
    }

    /// The hardest push while moving; picking up the phone in a parked car does not count.
    mutating func feel(_ push: CarPush, isMoving: Bool) {
        if isMoving, push.size > peak?.size ?? 0 { peak = push }
    }

    private mutating func follow(_ rpm: Double, _ mph: Double, throttle: Double, at now: Double) {
        guard var s = shift else { return }
        s.speed = mph
        s.lowest = min(s.lowest, rpm)
        // Only the accelerator makes a blip. Revs that rise without it are the wheels dragging the engine round as the clutch bites.
        if throttle > 5 { s.throttleAt = now }
        if let at = s.throttleAt, now - at <= 0.3 { s.blip = max(s.blip ?? 0, rpm) }
        shift = s
    }

    /// Takes a gear once the revs have fitted it for a moment, and drops it once they have stopped fitting for longer.
    private mutating func findGear(_ rpm: Double, _ mph: Double, at now: Double) {
        let ratio = mph > 3 ? rpm / mph / trim : 0
        if let gear {
            if abs(ratio / Gearing.revsPerMph(gear) - 1) <= 0.1 { lostSince = nil; return }
            if lostSince == nil { lostSince = now }
            if now - lostSince! > 0.3 { self.gear = nil }
            return
        }
        guard let found = Gearing.gear(revsPerMph: ratio) else { likely = nil; return }
        if likely?.gear != found { likely = (found, now) }
        if now - likely!.since >= 0.15 { (gear, gearSince, lostSince) = (found, now, nil) }
    }

    /// 0.35 seconds after the clutch is released, the revs show which gear the driver chose.
    private mutating func grade(at now: Double) -> Downshift? {
        guard let s = shift, let released = s.released else { return nil }
        guard now - released < 1.5 else { shift = nil; return nil }
        guard now - released >= 0.35, let gear else { return nil }
        shift = nil
        guard gear < s.from else { return nil }
        let target = revs(gear, s.speed), actual = Int(WebMath.round(s.blip ?? s.lowest)), delta = actual - target
        let graded = Downshift(stamp: ReadingText.clock(elapsed), from: s.from, to: gear, target: target, actual: actual, delta: delta, score: Downshift.grade(delta: delta))
        downshifts = Array(([graded] + downshifts).prefix(10))
        shiftCount += 1
        modeEvents += 1
        return graded
    }

    private func revs(_ gear: Int, _ mph: Double) -> Int { Int(WebMath.round(Gearing.revsPerMph(gear) * trim * mph)) }

    /// `car` must hold only fresh readings.
    func snapshot(_ car: CarReadings, push: CarPush?, mode: DriveMode) -> DriveSnapshot {
        let rpm = Self.rpm(car), mph = Self.mph(car), clutch = Self.isClutchIn(car), hasEngine = rpm != nil && mph != nil
        var s = DriveSnapshot(source: .car, mode: mode, speed: mph, rpm: rpm, throttle: car.accelerator, coolant: car.coolant, intake: car.intake, fuel: car.fuel, clutch: clutch)
        if clutch == true { s.gearCaption = "SHIFTING" }
        else if let rpm, let mph {
            if let gear { s.gear = String(gear) }
            // Standing still with the clutch out and the engine running is only possible in neutral.
            else if mph < 1, rpm > 400, clutch == false { s.gear = "N" }
            else if mph >= 1 { s.gearCaption = "CALCULATING" }
        }
        s.gx = push?.right
        s.gy = push?.forward
        s.peakG = peak?.size
        s.peakAt = peak.map { CGPoint(x: $0.right, y: $0.forward) }
        s.chassis.brakeBar = car.brake
        s.chassis.steering = car.steering
        s.chassis.yaw = car.yaw
        if let wheels = car.wheels { s.chassis.wheels = wheels.map { max(0, $0) * Self.milesPerKm } }
        s.chassis.mapKpa = car.manifold
        s.chassis.baroKpa = car.barometer
        s.distance = distance
        s.elapsed = elapsed
        s.averageSpeed = elapsed >= 1 ? distance / elapsed * 3600 : nil
        s.maxSpeed = maxSpeed
        if hasEngine, let gear, let rpm, let mph {
            s.shiftCue = ShiftCue(rpm: rpm, gear: gear, isPulling: clutch == false && mph > 1 && (car.accelerator ?? 0) > 5 && (car.brake ?? 0) <= 5, mode: mode)
        }
        if hasEngine, clutch == true, let from = shift?.from, let mph {
            let target = revs(from - 1, mph)
            if Double(target) <= Self.redline { s.blipTarget = target }
        }
        s.downshifts = downshifts
        s.shiftCount = shiftCount
        s.modeEvents = modeEvents
        return s
    }
}

/// How hard the car is accelerating, in g.
struct CarPush: Equatable {
    var right, forward: Double
    var size: Double { hypot(right, forward) }
}

extension CarPush {
    /// From the phone's own sensors, in the screen's directions: right, up, out of the glass. Gravity points down.
    /// Assumes that the screen faces straight back; how far it leans does not matter.
    init?(felt: [Double], gravity: [Double]) {
        func dot(_ a: [Double], _ b: [Double]) -> Double { zip(a, b).map(*).reduce(0, +) }
        func unit(_ v: [Double]) -> [Double]? { let size = dot(v, v).squareRoot(); return size > 0.3 ? v.map { $0 / size } : nil }
        guard let up = unit(gravity.map { -$0 }), let side = unit([1 - up[0] * up[0], -up[0] * up[1], -up[0] * up[2]]) else { return nil }
        let ahead = [up[1] * side[2] - up[2] * side[1], up[2] * side[0] - up[0] * side[2], up[0] * side[1] - up[1] * side[0]]
        // iOS reports the push that is felt, which is opposite to the way the car speeds up.
        self.init(right: -dot(felt, side), forward: -dot(felt, ahead))
    }

    /// Evens out bumps in the road.
    mutating func ease(towards next: CarPush, seconds: Double) {
        let share = 1 - exp(-seconds / 0.2)
        right += (next.right - right) * share
        forward += (next.forward - forward) * share
    }
}
