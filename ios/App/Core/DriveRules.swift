import Foundation

struct Readings: Equatable {
    var speed = 46.0, rpm = 3600.0, gear = 3
    var coolant = 91.0, intake = 25.0, load = 42.0, throttle = 31.0
    var gx = 0.1, gy = 0.12, g = 0.16
    var volts = 14.2, mpg = 31.2, brake = 0.0, fuel = 68.0
    var clutch = false, neutralConfirmed = false
}

/// One graded rev-matched downshift.
struct Downshift: Equatable {
    let stamp: String
    let from, to, target, actual, delta, score: Int

    var isMatched: Bool { abs(delta) <= 100 }
    var verdict: String { isMatched ? "Matched" : delta < 0 ? "Short blip" : "Over blip" }
    var signedDelta: String { (delta > 0 ? "+" : "−") + String(abs(delta)) }
    var notice: String { "\(from) → \(to) · \(verdict) · \(signedDelta) rpm · \(score)/100" }

    static func grade(delta: Int) -> Int {
        let off = Double(abs(delta))
        return Int(WebMath.round(WebMath.clamp(off <= 100 ? 100 - max(0, off - 20) * 0.0625 : 95 - (off - 100) * 0.14, 45, 100)))
    }

    /// The pure rev-match average, or nil with nothing to average.
    static func average(_ shifts: [Downshift]) -> Int? {
        shifts.isEmpty ? nil : Int(WebMath.round(Double(shifts.map(\.score).reduce(0, +)) / Double(shifts.count)))
    }

    /// The mode-weighted Drive School score. The non-rev-match parts are fixed mock values.
    static func modeScore(_ shifts: [Downshift], mode: DriveMode) -> Int {
        let rev = Double(shifts.map(\.score).reduce(0, +)) / Double(shifts.count)
        switch mode {
        case .perf: return Int(WebMath.round(rev * 0.6 + 94 * 0.25 + 90 * 0.15))
        case .eco: return Int(WebMath.round(rev * 0.1 + 89 * 0.5 + 94 * 0.4))
        case .city: return Int(WebMath.round(rev * 0.3 + 94 * 0.5 + 92 * 0.2))
        }
    }
}

enum ShiftCue: String {
    case contextOnly = "context-only", rising, shift, grace, late

    /// `isPulling`: under power in a gear that is certain, neither braking nor on the clutch.
    init(rpm: Double, gear: Int, isPulling: Bool, mode: DriveMode) {
        let window = mode.shiftWindow
        if !isPulling || !(1..<6).contains(gear) { self = .contextOnly }
        else if window.contains(rpm) { self = .shift }
        else if rpm > window.upperBound + 250 { self = .late }
        else { self = rpm > window.upperBound ? .grace : .rising }
    }

    enum Lamp: String { case off = "o", amber = "a", green = "g", red = "r" }

    /// Nine lamps that fill from both ends over the last fifth of the revs below the window.
    func lamps(rpm: Double, mode: DriveMode, count: Int = 9) -> [Lamp] {
        switch self {
        case .contextOnly: return Array(repeating: .off, count: count)
        case .shift: return Array(repeating: .green, count: count)
        case .late: return Array(repeating: .red, count: count)
        case .grace: return Array(repeating: .amber, count: count)
        case .rising:
            let low = mode.shiftWindow.lowerBound, start = low * 0.8, pairs = count / 2
            let lit = max(0, min(pairs, Int(((rpm - start) / (low - start) * Double(pairs)).rounded(.up))))
            return (0..<count).map { min($0, count - 1 - $0) < lit ? .amber : .off }
        }
    }
}

/// Thresholds are mock values, unverified on the car.
enum DriveWarning: Equatable {
    case coolant(Double), voltage(Double)

    init?(coolant: Double?, volts: Double?) {
        if let coolant, coolant > 108 { self = .coolant(coolant) } else if let volts, volts < 12.2 { self = .voltage(volts) } else { return nil }
    }
    /// The dial that shows the reading in question.
    var gauge: GaugeKind { if case .coolant = self { .coolant } else { .battery } }
    var label: String { if case .coolant = self { "COOLANT HIGH" } else { "LOW VOLTAGE" } }
    var short: String { if case .coolant = self { "COOLANT" } else { "VOLTS" } }
    var unit: String { if case .coolant = self { "°C" } else { "V" } }
    var value: String {
        switch self {
        case .coolant(let c): WebMath.whole(c)
        case .voltage(let v): WebMath.fixed(v, 1)
        }
    }
}

/// An animation fixture only, not a validated power estimate.
struct DemoPower: Equatable {
    let hp, torque: Double

    init?(rpm: Double, throttle: Double) {
        guard (0...8000).contains(rpm), (0...100).contains(throttle) else { return nil }
        let curve: [(Double, Double)] = [(0, 0), (800, 20), (1500, 85), (2500, 125), (3600, 142), (4600, 148), (6000, 135.7), (6800, 115), (8000, 85)]
        var torque = 0.0
        for i in 1..<curve.count where rpm <= curve[i].0 {
            let (a, x) = curve[i - 1], (b, y) = curve[i]
            torque = (x + (y - x) * (rpm - a) / (b - a)) * throttle / 100
            break
        }
        self.torque = torque
        hp = torque * rpm / 5252
    }
}

/// Chassis readings for the Dynamics window. Nil means unavailable. Wheel speeds are in mph: front left, front right, rear left, rear right.
struct Dynamics: Equatable {
    var brakeBar, steering, yaw: Double?
    var wheels: [Double?] = [nil, nil, nil, nil]
    var mapKpa, baroKpa, lambda, o2Volts, oilEstimateC: Double?
}

extension Dynamics {
    /// The simulated drive's.
    init(_ r: Readings, clock: Double) {
        self.init()
        let moving = r.speed > 1, pace = min(r.speed, 60)
        let steer = moving ? sin(clock * 0.39) * 36 : 0
        let delta = moving ? steer / 180 * pace * 0.018 : 0
        brakeBar = r.brake * 0.8
        steering = steer
        yaw = moving ? steer * pace / 150 : 0
        wheels = [r.speed + delta, r.speed - delta, r.speed + delta * 0.8, r.speed - delta * 0.8].map { max(0, $0) }
        mapKpa = r.speed < 1 ? 31 : WebMath.clamp(29 + r.throttle * 0.71, 22, 101)
        baroKpa = 100
        lambda = r.throttle > 75 ? 0.87 : 1 + sin(clock * 0.8) * 0.012
        o2Volts = 0.65 + 0.065 * sin(clock * 1.85) + 0.015 * sin(clock * 4.2)
        oilEstimateC = 98 + sin(clock * 0.035) * 1.5
    }
}

/// A needle as a sprung, damped mass chasing its target angle.
struct Needle: Equatable {
    struct Feel { let rate, damping, rest: Double }
    static let tach = Feel(rate: 30, damping: 0.7, rest: -136)
    static let speed = Feel(rate: 14, damping: 0.88, rest: -132)
    static let load = Feel(rate: 20, damping: 0.76, rest: -136)

    var angle: Double
    var velocity = 0.0

    mutating func step(to target: Double, dt: Double, feel: Feel) {
        guard target.isFinite, dt.isFinite, dt > 0 else { return }
        let n = max(1, (dt / 0.004).rounded(.up)), h = dt / n
        for _ in 0..<Int(n) {
            velocity += (feel.rate * feel.rate * (target - angle) - 2 * feel.damping * feel.rate * velocity) * h
            angle += velocity * h
        }
        if abs(target - angle) < 0.01, abs(velocity) < 0.05 { angle = target; velocity = 0 }
    }
}
