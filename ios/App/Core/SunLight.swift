import Foundation

/// Where the sun is in the sky, in degrees.
struct SunPosition: Equatable {
    /// Clockwise from true north, and height above the horizon.
    let azimuth, elevation: Double

    /// Low-precision almanac formula, good to a fraction of a degree.
    init(date: Date, latitude: Double, longitude: Double) {
        let rad = Double.pi / 180, d = (date.timeIntervalSince1970 * 1000).rounded(.down) / 86_400_000 - 10957.5
        func wrap(_ v: Double, _ turn: Double) -> Double { v.truncatingRemainder(dividingBy: turn) }
        let l = wrap(280.46 + 0.9856474 * d, 360), g = wrap(357.528 + 0.9856003 * d, 360) * rad
        let lambda = (l + 1.915 * sin(g) + 0.02 * sin(2 * g)) * rad, eps = (23.439 - 0.0000004 * d) * rad
        let ra = atan2(cos(eps) * sin(lambda), cos(lambda)), dec = asin(sin(eps) * sin(lambda))
        let ha = (wrap(18.697374558 + 24.06570982441908 * d, 24) * 15 + longitude) * rad - ra, phi = latitude * rad
        elevation = asin(sin(phi) * sin(dec) + cos(phi) * cos(dec) * cos(ha)) / rad
        azimuth = wrap(atan2(-sin(ha), tan(dec) * cos(phi) - sin(phi) * cos(ha)) / rad + 360, 360)
    }
}

/// The sun's direction as seen on the screen, and the way the viewer is facing.
struct SunOnScreen {
    let right, up, facing, heading: Double

    init(azimuth: Double, elevation: Double, axes: ScreenAxes) {
        let rad = Double.pi / 180
        let sun = [sin(azimuth * rad) * cos(elevation * rad), cos(azimuth * rad) * cos(elevation * rad), sin(elevation * rad)]
        func along(_ axis: [Double]) -> Double { sun[0] * axis[0] + sun[1] * axis[1] + sun[2] * axis[2] }
        right = along(axes.right)
        up = along(axes.up)
        facing = max(0, along(axes.out))
        // Top edge minus outward normal points ahead whether the phone is upright or lying flat.
        heading = (atan2(axes.up[0] - axes.out[0], axes.up[1] - axes.out[1]) / rad + 360).truncatingRemainder(dividingBy: 360)
    }
}

/// Moves the reflection smoothly towards wherever the sun says it should be.
struct ReflectionMotion {
    struct State { var angle = -34.0, x = 0.25, y = -0.25, fade = 1.0, power = 0.45 }

    private static let rest = -66.0, turnLimit = 110.0
    private(set) var state = State()
    private var target = State()
    private var speed = 0.0, fastLeft = 0.0
    private var input: (angle: Double, at: Double)?

    static func delta(_ a: Double, _ b: Double) -> Double {
        ((a - b + 540).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) - 180
    }
    static func smooth(_ a: Double, _ b: Double, _ v: Double) -> Double {
        let u = WebMath.clamp((v - a) / (b - a), 0, 1)
        return u * u * (3 - 2 * u)
    }

    mutating func aim(angle: Double, x: Double, y: Double, now: Double) {
        guard angle.isFinite, x.isFinite, y.isFinite else { return }
        var velocity = 0.0
        if let input, case let dt = now - input.at, dt > 0.002, dt < 0.5 {
            velocity = min(720, abs(Self.delta(angle, input.angle)) / dt)
            speed += (velocity - speed) * (1 - exp(-dt / 0.065))
        }
        if abs(angle - target.angle) > 24 || (velocity > 180 && abs(angle - state.angle) > 10) { fastLeft = 0.18 }
        input = (angle, now)
        // The highlight stays on the glass; it fades before it would leave.
        let travel = max(hypot(x, y * 0.75), abs(angle - Self.rest) / 100)
        let next = (angle: WebMath.clamp(angle, Self.rest - Self.turnLimit, Self.rest + Self.turnLimit), x: WebMath.clamp(x, -0.9, 0.9), y: WebMath.clamp(y, -0.75, 0.75), fade: 1 - Self.smooth(0.82, 1.25, travel))
        // Ignores a hand's tremble.
        if abs(next.angle - target.angle) < 0.18, hypot(next.x - target.x, next.y - target.y) < 0.004, abs(next.fade - target.fade) < 0.008 { return }
        (target.angle, target.x, target.y, target.fade) = next
    }

    mutating func setPower(_ power: Double) { if power.isFinite { target.power = WebMath.clamp(power, 0, 0.8) } }

    /// Slow changes take about 220 ms, abrupt ones about 45 ms, with no overshoot.
    mutating func step(_ seconds: Double) {
        let dt = WebMath.clamp(seconds, 0, 0.1)
        let error = max(abs(target.angle - state.angle), hypot(target.x - state.x, target.y - state.y) * 45)
        let urgency = fastLeft > 0 ? 1 : WebMath.clamp(max((error - 10) / 28, (speed - 45) / 180), 0, 1)
        fastLeft = max(0, fastLeft - dt)
        let alpha = 1 - exp(-dt / (0.22 - 0.175 * urgency))
        state.angle += (target.angle - state.angle) * alpha
        state.x += (target.x - state.x) * alpha
        state.y += (target.y - state.y) * alpha
        state.fade += (target.fade - state.fade) * (1 - exp(-dt / (urgency > 0.5 ? 0.065 : 0.14)))
        state.power += (target.power - state.power) * (1 - exp(-dt / 0.12))
        speed *= exp(-dt / 0.13)
    }
}

/// Turns the time, place and phone's direction into the light on the glass.
struct SunLight {
    /// What the phone knows. Without a location the web design's default place is used.
    struct Sky {
        var date: Date
        var latitude = 40.0, longitude = -95.0
        var isPlaceKnown = false
        /// Nil without a compass, as in the simulator; the simulated drive then supplies a heading.
        var axes: ScreenAxes?
    }
    enum Tone { case day, low, night }

    static let usualStrength = 0.45
    var strength = SunLight.usualStrength
    private(set) var motion = ReflectionMotion()
    private(set) var tone = Tone.day
    private(set) var elevation = 45.0
    private(set) var heading = 0.0
    /// The sun's bearing from straight ahead, clockwise.
    private(set) var bearing = 0.0

    mutating func step(_ dt: Double, now: Double, sky: Sky, routeHeading: @autoclosure () -> Double) {
        let sun = SunPosition(date: sky.date, latitude: sky.latitude, longitude: sky.longitude), rad = Double.pi / 180
        elevation = sun.elevation
        tone = elevation < -2 ? .night : elevation < 12 ? .low : .day
        let risen = max(elevation, 0), el = risen * rad
        let seen = sky.axes.map { SunOnScreen(azimuth: sun.azimuth, elevation: risen, axes: $0) }
        heading = seen?.heading ?? routeHeading()
        bearing = ReflectionMotion.delta(sun.azimuth, heading)

        let across, up, facing, height: Double
        if let seen {
            (across, up, facing, height) = (seen.right, seen.up, seen.facing, max(seen.up, 0))
        } else {
            // The car's frame: the screen faces the driver, leaning back by 20 degrees.
            let tilt = 20 * rad, ahead = cos(bearing * rad) * cos(el), above = sin(el)
            across = sin(bearing * rad) * cos(el)
            up = ahead * sin(tilt) + above * cos(tilt)
            facing = WebMath.clamp(-ahead * cos(tilt) + above * sin(tilt), 0, 1)
            height = above
        }
        let phi = atan2(across, max(up, 0.12)) / rad
        motion.aim(angle: -66 + phi, x: WebMath.clamp(sin(phi * rad) * 0.6, -0.7, 0.7), y: WebMath.clamp(0.35 - height * 0.85, -0.6, 0.45), now: now)
        motion.setPower(strength * ReflectionMotion.smooth(-5, 7, elevation) * (0.5 + 0.5 * facing) * (elevation < 10 ? 0.85 : 1) * 1.25)
        motion.step(dt)
    }
}

/// Made-up headings for the simulated drive: one lap of a circuit, so the car faces every way once.
struct RouteHeading {
    private let run: DemoRun
    private let distances: [Double]

    static let eco = RouteHeading(.eco), city = RouteHeading(.city), perf = RouteHeading(.perf)
    static func route(for mode: DriveMode) -> RouteHeading {
        switch mode {
        case .eco: eco
        case .city: city
        case .perf: perf
        }
    }

    private init(_ run: DemoRun) {
        self.run = run
        var sums = [0.0]
        for i in 1...780 { sums.append(sums[i - 1] + run.speed(at: Double(i) / 10) * 0.1) }
        distances = sums
    }

    func heading(at time: Double) -> Double {
        let i = WebMath.clamp(time * 10, 0, 780), low = Int(i), high = min(780, low + 1)
        let travelled = distances[low] + (distances[high] - distances[low]) * (i - Double(low))
        let turn = 70 + 360 * travelled / distances[780] + 14 * sin(time * 0.39) * min(1, run.speed(at: time) / 35)
        return (turn.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }
}
