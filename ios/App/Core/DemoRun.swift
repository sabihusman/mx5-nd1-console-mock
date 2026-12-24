import Foundation

/// One scripted 78-second drive per mode. Illustrative mock data, not measured on the car.
struct DemoRun {
    static let length = 78.0
    /// Mock road speed in mph at 6,800 RPM in each gear; index 0 is neutral.
    static let gearTop: [Double] = [0, 37, 63, 87, 121, 145, 168]
    static let step = 0.05

    /// Seconds and mph, joined with eased ramps.
    let points: [(time: Double, speed: Double)]
    /// The gear at every step of the run, so any moment can be shown directly.
    let gears: [Int]

    static let eco = DemoRun(.eco, [(0, 0), (3.5, 0), (8.5, 13.2), (13, 22.3), (18.5, 30.7), (25.5, 42.6), (33, 51), (37, 51), (45, 47), (51, 47), (59, 34), (65, 20), (70, 0), (78, 0)])
    static let city = DemoRun(.city, [(0, 0), (3.5, 0), (6.5, 13), (8, 15.7), (12, 26.5), (16.5, 36.5), (20.5, 36.5), (25.5, 22), (28.5, 0), (32, 0), (35, 13), (36.5, 15.7), (40.5, 26.5), (45, 36.5), (51, 50.7), (56.5, 50.7), (62, 40), (66, 24), (70, 0), (78, 0)])
    static let perf = DemoRun(.perf, [(0, 0), (3.5, 0), (7, 33), (9, 36.8), (12, 58), (13.8, 62.4), (18.5, 86), (24, 105), (28.5, 58), (33, 86), (38, 104), (42.5, 45), (45, 58), (46.8, 62.4), (51, 86), (55, 98), (58, 98), (63.5, 60), (67, 30), (70, 0), (78, 0)])

    static func run(for mode: DriveMode) -> DemoRun {
        switch mode {
        case .eco: eco
        case .city: city
        case .perf: perf
        }
    }

    private init(_ mode: DriveMode, _ points: [(time: Double, speed: Double)]) {
        self.points = points
        gears = Self.plan(points, window: mode.shiftWindow)
    }

    func speed(at time: Double) -> Double { Self.speed(points, at: time) }
    func gear(at time: Double) -> Int { gears[max(0, min(gears.count - 1, Int(WebMath.round(time / Self.step))))] }

    static func rpm(speed: Double, gear: Int) -> Double { speed / gearTop[gear] * 6800 }

    private static func speed(_ points: [(time: Double, speed: Double)], at time: Double) -> Double {
        for i in 1..<points.count where time <= points[i].time {
            let (a, b) = (points[i - 1], points[i])
            var f = (time - a.time) / (b.time - a.time)
            f = f * f * (3 - 2 * f)
            return a.speed + (b.speed - a.speed) * f
        }
        return 0
    }

    /// Upshifts three quarters of the way through the window. Downshifts once revs fall to the floor
    /// and the lower gear would still land below the window.
    private static func plan(_ points: [(time: Double, speed: Double)], window: ClosedRange<Double>) -> [Int] {
        let up = window.lowerBound + (window.upperBound - window.lowerBound) * 0.75
        let floor = up * 0.65, landing = window.lowerBound - 100
        var gear = 0
        return (0...Int(WebMath.round(length / step))).map { i in
            let time = Double(i) * step, speed = speed(points, at: time)
            let rising = Self.speed(points, at: min(length, time + step)) > speed
            if speed < 1 { gear = 0 } else {
                if gear == 0 { gear = 1 }
                if rising, gear < 6, rpm(speed: speed, gear: gear) >= up { gear += 1 }
                while gear > 1, rpm(speed: speed, gear: gear) < floor, rpm(speed: speed, gear: gear - 1) <= landing { gear -= 1 }
            }
            return gear
        }
    }
}
