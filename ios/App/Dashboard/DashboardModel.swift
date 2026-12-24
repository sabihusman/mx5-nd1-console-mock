import SwiftUI

/// Runs the simulated drive and holds what the dials show.
@MainActor @Observable
final class DashboardModel {
    /// Readings refresh about 20 times a second, so digits stay readable; needles move every frame.
    private(set) var shown: DriveSimulation
    private(set) var tachAngle = Needle.tach.rest
    private(set) var speedAngle = Needle.speed.rest
    private(set) var trail: [CGPoint] = []
    var unit = SpeedUnit.mph
    var light = GlassLight()

    @ObservationIgnored var reducesMotion = false
    @ObservationIgnored private var drive: DriveSimulation
    @ObservationIgnored private var tach = Needle(angle: Needle.tach.rest)
    @ObservationIgnored private var speed = Needle(angle: Needle.speed.rest)
    @ObservationIgnored private var sinceRefresh = Double.infinity
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var lastFrame: CFTimeInterval?

    static let trailLength = 45

    init(drive: DriveSimulation = DriveSimulation()) {
        self.drive = drive
        shown = drive
    }

    var text: ReadingText { ReadingText(drive: shown, unit: unit) }
    var isMoving: Bool { shown.readings.speed > 3 }

    /// The needles chase the readings on show, so a needle and its number always agree.
    private var tachTarget: Double { -136 + shown.readings.rpm / 8000 * 272 }
    private var speedTarget: Double {
        -132 + WebMath.round(shown.readings.speed * unit.perMile) / (unit == .mph ? 160 : 260) * 264
    }

    func tick(_ seconds: Double) {
        let dt = min(max(0, seconds), 0.06)
        drive.step(dt)
        tach.step(to: tachTarget, dt: dt, feel: Needle.tach)
        speed.step(to: speedTarget, dt: dt, feel: Needle.speed)
        sinceRefresh += seconds
        if sinceRefresh > 0.045 {
            sinceRefresh = 0
            shown = drive
            trail.append(CGPoint(x: shown.readings.gx, y: shown.readings.gy))
            if trail.count > Self.trailLength { trail.removeFirst() }
        }
        if reducesMotion {
            tach = Needle(angle: tachTarget)
            speed = Needle(angle: speedTarget)
        }
        tachAngle = tach.angle
        speedAngle = speed.angle
    }

    func start() {
        guard link == nil else { return }
        lastFrame = nil
        let link = CADisplayLink(target: FrameTarget(self), selector: #selector(FrameTarget.frame))
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    /// A display link keeps its target alive, so it holds this instead of the model.
    private final class FrameTarget: NSObject {
        weak var model: DashboardModel?
        init(_ model: DashboardModel) { self.model = model }
        @objc func frame(_ link: CADisplayLink) {
            MainActor.assumeIsolated {
                guard let model else { return link.invalidate() }
                model.tick(model.lastFrame.map { link.timestamp - $0 } ?? 0)
                model.lastFrame = link.timestamp
            }
        }
    }
}
