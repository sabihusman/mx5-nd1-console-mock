#if DEBUG
import Foundation

/// A made-up minute behind the wheel, for tests and the simulator: up through four gears, two downshifts and a stop.
/// The first downshift is matched and the second overshoots.
struct PretendCar {
    static let length = 60.0
    /// Its revs run a little higher than the published gearing says, as on worn tyres.
    static let trim = 1.02
    static let blips = [3: -15.0, 2: 160]

    let mph, rpm, throttle, brake, steering: Double
    let gear: Int, isClutchIn: Bool

    private static let speeds: [(time: Double, mph: Double)] = [(0, 0), (6, 0), (12, 20), (17, 33), (23, 45), (33, 45), (39, 32), (44, 24), (50, 0), (60, 0)]
    /// When the clutch goes down, for how long, and the gear it comes up in; 0 is neutral.
    private static let shifts: [(time: Double, seconds: Double, gear: Int)] = [(4, 2.5, 1), (12, 0.7, 2), (17, 0.7, 3), (23, 0.7, 4), (35, 0.8, 3), (41, 0.8, 2), (47, 4, 0)]

    private static func speed(at t: Double) -> Double {
        for (a, b) in zip(speeds, speeds.dropFirst()) where t <= b.time { return a.mph + (b.mph - a.mph) * (t - a.time) / (b.time - a.time) }
        return 0
    }

    init(at time: Double) {
        let t = time.truncatingRemainder(dividingBy: Self.length), mph = Self.speed(at: t)
        func revs(_ gear: Int) -> Double { gear == 0 ? 850 : max(850, Gearing.revsPerMph(gear) * Self.trim * mph) }
        let i = Self.shifts.lastIndex { $0.time <= t }, to = i.map { Self.shifts[$0].gear } ?? 0, from = i.flatMap { $0 > 0 ? Self.shifts[$0 - 1].gear : nil } ?? 0
        let gaining = Self.speed(at: t + 0.1) - mph
        var rpm = revs(to), throttle = mph > 1 ? (gaining > 0.01 ? 38 : gaining < -0.01 ? 0 : 12) : 0.0, isClutchIn = false
        if let i, t - Self.shifts[i].time < Self.shifts[i].seconds {
            let f = (t - Self.shifts[i].time) / Self.shifts[i].seconds
            isClutchIn = true
            throttle = 0
            if to != 0, to < from {
                // The revs sag, a stab of throttle lifts them, and they hold until the clutch comes up.
                let peak = revs(to) + (Self.blips[to] ?? 0), low = revs(from) - 250
                rpm = f < 0.3 ? revs(from) - 250 * f / 0.3 : f < 0.7 ? low + (peak - low) * (f - 0.3) / 0.4 : peak
                throttle = f > 0.3 && f < 0.7 ? 45 : 0
            } else { rpm = revs(from) + (revs(to) - revs(from)) * min(1, f / 0.8) }
        }
        (self.mph, self.rpm, self.throttle, self.isClutchIn, gear) = (mph, rpm, throttle, isClutchIn, to)
        brake = gaining < -0.2 ? 18 : 0
        steering = mph > 1 ? sin(t * 0.4) * 30 : 0
    }

    func bytes(_ signal: CarSignal) -> [Int] {
        func word(_ value: Double) -> [Int] { let n = Int(value.rounded()); return [n >> 8 & 255, n & 255] }
        let kmh = mph * 1.609344
        switch signal {
        case .engine: return word(rpm * 4) + word(kmh * 100) + word(throttle * 640) + [0, 0]
        case .clutchSwitch: return [0, 0, 0, isClutchIn ? 2 : 1, 0, 0, 0, 0]
        case .clutch: return [isClutchIn ? 187 : 0, 0, 0, 0, 0x0E, 0x64, 0, 0]
        case .brake:
            let bar = Int((brake + 40) * 1000), yaw = Int(steering * mph / 15) & 0x7FF
            return [0, 0, yaw >> 3, (yaw & 7) << 5 | bar >> 16, bar >> 8 & 255, bar & 255, 0, 0]
        case .steering: return word(16000 - steering * 10) + [0, 0, 0, 0, 0, 0]
        case .gear: return [0x63, 0, gear << 1, 0, 0, 0, Int(30 + throttle), 0]
        case .gearRatio: return [0, 0, 0, 0, (gear == 0 ? 2 : 1) << 3, 0] + word(gear == 0 ? 0 : [4300, 3000, 2000, 1600, 1300, 1000][gear - 1])
        case .wheels: return word((kmh + 100) * 100) + word((kmh + 100) * 100) + word((kmh + 100) * 100) + word((kmh + 100) * 100)
        case .coolant: return [131, 0, 0, 0, 0, 0, 0, 0]
        case .fuel: return [0x40, 0, 0, 0, 0, 0, 0, 0]
        case .intake: return [0, 0, 0, 0, 65, 0, 0, 0]
        }
    }
}
#endif
