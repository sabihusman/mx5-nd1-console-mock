import Foundation

/// The mode knob's detented turn: load up against the spring, snap over the cam, overshoot, settle.
/// A move of more than one stop clicks through each stop on the way.
struct KnobTurn {
    static let stop = 55.0
    static func angle(for mode: DriveMode) -> Double { [.eco: -stop, .city: 0, .perf: stop][mode]! }

    struct Step { let angle, milliseconds: Double; let curve: (Double, Double, Double, Double); var lands = false }
    let start: Double
    let steps: [Step]

    init(from: Double, to: Double) {
        start = from
        let direction = to > from ? 1.0 : -1.0, stops = max(1, Int((abs(to - from) / Self.stop).rounded()))
        let easeOut = (0.0, 0.0, 0.58, 1.0), easeInOut = (0.42, 0.0, 0.58, 1.0)
        steps = (1...stops).flatMap { i -> [Step] in
            let next = from + direction * Self.stop * Double(i), last = i == stops
            let snap = [Step(angle: next - direction * (Self.stop - 9), milliseconds: i == 1 ? 130 : 80, curve: (0.2, 0.7, 0.4, 1)),
                        Step(angle: next + direction * (last ? 7 : 4), milliseconds: last ? 70 : 60, curve: (0.6, 0, 1, 0.7), lands: true)]
            return snap + (last
                ? [Step(angle: next - direction * 3, milliseconds: 75, curve: easeInOut), Step(angle: next + direction * 1.2, milliseconds: 65, curve: easeInOut), Step(angle: next, milliseconds: 60, curve: easeOut)]
                : [Step(angle: next, milliseconds: 45, curve: easeOut)])
        }
    }

    var duration: Double { steps.reduce(0) { $0 + $1.milliseconds } }
    /// When the knob drops into each stop.
    var landings: [Double] {
        var time = 0.0
        return steps.compactMap { time += $0.milliseconds; return $0.lands ? time : nil }
    }

    func angle(at milliseconds: Double) -> Double {
        var from = start, time = milliseconds
        for step in steps {
            if time < step.milliseconds { return from + (step.angle - from) * Self.ease(max(0, time / step.milliseconds), step.curve) }
            time -= step.milliseconds
            from = step.angle
        }
        return from
    }

    /// A CSS cubic-bezier curve.
    static func ease(_ x: Double, _ c: (Double, Double, Double, Double)) -> Double {
        func bezier(_ t: Double, _ a: Double, _ b: Double) -> Double { 3 * a * t * (1 - t) * (1 - t) + 3 * b * t * t * (1 - t) + t * t * t }
        if x <= 0 { return 0 }
        if x >= 1 { return 1 }
        var low = 0.0, high = 1.0
        for _ in 0..<24 {
            let t = (low + high) / 2
            if bezier(t, c.0, c.2) < x { low = t } else { high = t }
        }
        return bezier((low + high) / 2, c.1, c.3)
    }
}
