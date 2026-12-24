import CoreGraphics
import Observation

/// What one dial shows, or one window's lamps and bottom line. Needles and light move every frame; readings change about
/// 20 times a second, and the dials take turns so that no single frame has to draw them all.
@MainActor @Observable
final class DialFeed {
    private(set) var shown: DriveSnapshot
    private(set) var trail: [CGPoint]
    private(set) var tachAngle: Double
    private(set) var speedAngle: Double
    private(set) var loadAngle: Double
    private(set) var light: GlassLight

    @ObservationIgnored unowned let model: DashboardModel
    var stage: DialStage { model.stage }
    var layout: GaugeLayout { model.layout }
    var unit: SpeedUnit { model.unit }
    var warning: DriveWarning? { model.warning }
    var isMoving: Bool { model.isMoving }
    var text: ReadingText { ReadingText(drive: shown, unit: unit) }

    init(_ model: DashboardModel) {
        self.model = model
        shown = model.shown
        trail = model.trail
        tachAngle = model.tachAngle
        speedAngle = model.speedAngle
        loadAngle = model.loadAngle
        light = model.light
    }

    func move() {
        set(\.tachAngle, model.tachAngle)
        set(\.speedAngle, model.speedAngle)
        set(\.loadAngle, model.loadAngle)
        set(\.light, model.light)
    }

    func read() {
        set(\.shown, model.shown)
        set(\.trail, model.trail)
    }

    /// Setting even the same value redraws whatever reads it.
    private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<DialFeed, Value>, _ value: Value) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }
}

/// The feeds of one window, in the order they take their turns: the shift lights cannot wait.
@MainActor
struct WindowFeeds {
    let line, panel: DialFeed
    let dials: [DialID: DialFeed]
    let all: [DialFeed]

    init(_ model: DashboardModel, window: ConsoleWindow) {
        let ids = DialSpot.all(in: window).map(\.id)
        (line, panel) = (DialFeed(model), DialFeed(model))
        dials = Dictionary(uniqueKeysWithValues: ids.map { ($0, DialFeed(model)) })
        all = [line] + ids.compactMap { [dials] in dials[$0] } + (window == .school ? [panel] : [])
    }
}
