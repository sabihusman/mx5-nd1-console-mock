import Foundation

/// Two dials on a heavy drum behind the glass. A sideways drag turns it; let go and it settles on one of them.
struct DialRoll {
    let slot: GaugeSlot
    let direction: Int          // 1 turns to the next dial
    let from, to: GaugeKind
    let size: Double            // the glass's diameter; dragging that far is a full turn
    private(set) var angle = 0.0
    private(set) var velocity = 0.0
    private(set) var target = 0.0
    private(set) var isSettling = false

    init(slot: GaugeSlot, direction: Int, from: GaugeKind, to: GaugeKind, size: Double) {
        self.slot = slot; self.direction = direction; self.from = from; self.to = to; self.size = size
    }

    static func angle(along: Double, size: Double) -> Double { WebMath.clamp(along / size * 90, -90, 90) }

    /// Carries on past halfway, or on a flick (speed in pixels per millisecond); otherwise turns back.
    static func rest(angle: Double, velocity: Double) -> Double {
        guard angle != 0 else { return 0 }
        let side = angle > 0 ? 1.0 : -1.0
        return abs(angle) >= 45 || velocity * side >= 0.45 ? side * 90 : 0
    }

    mutating func drag(along: Double) { target = Self.angle(along: along, size: size) }
    mutating func release(velocity: Double) { settle(on: Self.rest(angle: target, velocity: velocity)) }
    mutating func settle(on angle: Double) { target = angle; isSettling = true }

    /// A sprung, damped mass, so letting go continues the motion instead of restarting it.
    mutating func step(_ seconds: Double) {
        let dt = WebMath.clamp(seconds, 0, 0.05), w = isSettling ? 9.0 : 22, n = max(1, (dt / 0.004).rounded(.up)), h = dt / n
        for _ in 0..<Int(n) {
            velocity += (w * w * (target - angle) - 2 * w * velocity) * h
            angle += velocity * h
        }
    }

    var hasArrived: Bool { isSettling && abs(target - angle) < 0.2 && abs(velocity) < 3 }
    var turns: Bool { target != 0 }
}

/// A dial held up large for five seconds.
struct DialDetail {
    static let size = 300.0, openSeconds = 0.56, closeSeconds = 0.34, turnBackSeconds = 0.32, showSeconds = 5.0

    let id: DialID
    let source: DialSpot
    private(set) var elapsed = 0.0
    private(set) var closing: (from: Double, elapsed: Double)?   // how far out it was when it began to close

    init(source: DialSpot) { id = source.id; self.source = source }

    /// Over the dial it came from, but clear of the screen's edges.
    static func centre(for source: CGPoint) -> CGPoint {
        let half = size / 2, canvas = CGSize(width: 874, height: 402)
        return CGPoint(x: WebMath.clamp(source.x, 59 + half + 10, canvas.width - 59 - half - 10), y: WebMath.clamp(source.y, 32 + half, canvas.height - 21 - 30 - half))
    }

    /// Position, 0 to 1, of a sprung mass after release, for a damping ratio and natural frequency.
    static func spring(_ t: Double, damping z: Double, frequency w: Double) -> Double {
        guard t > 0 else { return 0 }
        if z >= 1 { return 1 - (1 + w * t) * exp(-w * t) }
        let wd = w * (1 - z * z).squareRoot()
        return 1 - exp(-z * w * t) * (cos(wd * t) + z * w / wd * sin(wd * t))
    }

    private var opened: Double { elapsed >= Self.openSeconds ? 1 : Self.spring(elapsed, damping: 0.82, frequency: 15) }

    /// 0 where it came from, 1 at full size. Goes slightly past 1 on the way.
    var progress: Double {
        guard let closing else { return opened }
        let isTurningBack = closing.from != 1, length = isTurningBack ? Self.turnBackSeconds : Self.closeSeconds
        if closing.elapsed >= length { return 0 }
        let done = isTurningBack ? KnobTurn.ease(closing.elapsed / length, (0.4, 0, 0.3, 1)) : Self.spring(closing.elapsed, damping: 1, frequency: 26)
        return closing.from * (1 - done)
    }

    /// The dimming, shadow and title fade separately.
    var presence: Double { closing.map { max(0, 1 - $0.elapsed / 0.3) } ?? min(1, elapsed / 0.3) }
    var titleOpacity: Double { closing.map { max(0, 1 - $0.elapsed / 0.12) } ?? WebMath.clamp((elapsed - 0.28) / 0.18, 0, 1) }
    var isDone: Bool { closing.map { $0.elapsed >= ($0.from == 1 ? Self.closeSeconds : Self.turnBackSeconds) } ?? false }

    mutating func skipToOpen() { elapsed = max(elapsed, Self.openSeconds) }
    mutating func close() { if closing == nil { closing = (opened, 0) } }
    mutating func step(_ seconds: Double, stays: Bool) {
        if let now = closing { closing = (now.from, now.elapsed + seconds); return }
        elapsed += seconds
        if elapsed >= Self.showSeconds, !stays { close() }
    }
}
