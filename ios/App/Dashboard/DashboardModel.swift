import SwiftUI

enum Theme: String { case dark, light }

/// Holds what the dials show, from the simulated drive or from the car.
@MainActor @Observable
final class DashboardModel {
    /// Readings refresh about 20 times a second, so digits stay readable; needles move every frame. The dials read these from
    /// their own feeds: nothing here tells SwiftUI that it changed.
    @ObservationIgnored private(set) var shown: DriveSnapshot
    @ObservationIgnored private(set) var tachAngle = Needle.tach.rest
    @ObservationIgnored private(set) var speedAngle = Needle.speed.rest
    @ObservationIgnored private(set) var loadAngle = Needle.load.rest
    @ObservationIgnored private var feeds: [ConsoleWindow: WindowFeeds] = [:]
    /// On while the app runs by itself; a test that steps it wants every dial up to date at once.
    @ObservationIgnored var takesTurns = false
    /// Dials yet to take in the newest readings.
    @ObservationIgnored private var waiting: ArraySlice<DialFeed> = []
    private(set) var warning: DriveWarning?
    /// The car is chosen but its engine messages are not arriving.
    private(set) var isMissingCar = false
    private(set) var isMoving = false
    /// How many times as bright as the rest of the screen the shift lights shine.
    private(set) var lampGain = 1.0
    /// How many times as bright as white the screen can go now, and at most. It gives more only when something asks for it.
    @ObservationIgnored var brightestGain: () -> (now: Double, most: Double) = { (1, 1) }
    private(set) var knobAngle: Double
    /// False while the mode knob is turning; its label lights once it drops into place.
    private(set) var knobHasLanded = true
    private(set) var notice: String?
    let stage: DialStage
    let car: CarLink
    /// Choosing the car connects to it and starts a new trip.
    var source: DriveSource {
        didSet {
            guard source != oldValue else { return }
            defaults?.set(source.rawValue, forKey: Self.sourceKey)
            if source == .car { startTrip(); car.connect() } else { car.disconnect() }
            refresh()
        }
    }
    var layout: GaugeLayout { stage.layout }
    var window: ConsoleWindow {
        get { stage.window }
        set { stage.window = newValue }
    }
    @ObservationIgnored private(set) var trail: [CGPoint] = []
    var unit: SpeedUnit { didSet { defaults?.set(unit.rawValue, forKey: Self.unitKey) } }
    var theme: Theme { didSet { defaults?.set(theme.rawValue, forKey: Self.themeKey) } }
    /// What the dash behind the dials is made of.
    var backdrop: Backdrop { didSet { defaults?.set(backdrop.rawValue, forKey: Self.backdropKey) } }
    /// How bright the reflections on the glass are, 0 to 0.8.
    var reflection: Double { didSet { sun.strength = reflection; defaults?.set(reflection, forKey: Self.reflectionKey) } }
    var showsCompass: Bool { didSet { defaults?.set(showsCompass, forKey: Self.compassKey) } }
    @ObservationIgnored private(set) var light = GlassLight()
    private(set) var compass = SunCompass.Reading()
    /// Supplies the time, place and the way the phone is held. Without it the light stays at early afternoon.
    @ObservationIgnored var sky: (() -> SunLight.Sky)?
    /// Supplies how hard the car is accelerating, by the phone's sensors.
    @ObservationIgnored var push: (() -> CarPush?)?
    @ObservationIgnored private(set) var sun = SunLight()
    @ObservationIgnored private var clock = 0.0
    @ObservationIgnored private var isDaylight = false

    @ObservationIgnored var reducesMotion = false { didSet { stage.reducesMotion = reducesMotion } }
    @ObservationIgnored private var drive: DriveSimulation
    @ObservationIgnored private var carDrive = CarDrive()
    @ObservationIgnored private var easedPush: CarPush?
    @ObservationIgnored private var tach = Needle(angle: Needle.tach.rest)
    @ObservationIgnored private var speed = Needle(angle: Needle.speed.rest)
    @ObservationIgnored private var load = Needle(angle: Needle.load.rest)
    @ObservationIgnored private var turn: (path: KnobTurn, elapsed: Double)?
    @ObservationIgnored private var noticeLeft = 0.0
    @ObservationIgnored private let click = UIImpactFeedbackGenerator(style: .light)
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private var sinceRefresh = Double.infinity
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var lastFrame: CFTimeInterval?

    static let trailLength = 45
    /// Seconds between new readings.
    private static let refreshTime = 0.045

    /// The web app's name for the saved driving mode.
    private static let modeKey = "mx5-study-mode"
    private static let themeKey = "mx5-study-theme-v1"
    /// The web app does not save these, so the names are the app's own.
    private static let unitKey = "mx5-study-unit", reflectionKey = "mx5-study-reflection", compassKey = "mx5-study-compass", sourceKey = "mx5-study-source", backdropKey = "mx5-study-background"

    /// Without `defaults`, nothing is read or saved.
    init(mode: DriveMode? = nil, layout: GaugeLayout? = nil, defaults: UserDefaults? = nil, car: CarLink? = nil) {
        let saved = defaults?.string(forKey: Self.modeKey).flatMap(DriveMode.init)
        let drive = DriveSimulation(mode: mode ?? saved ?? .city)
        self.drive = drive
        self.car = car ?? CarLink()
        source = defaults?.string(forKey: Self.sourceKey).flatMap(DriveSource.init) ?? .demo
        stage = DialStage(layout: layout, defaults: defaults)
        self.defaults = defaults
        theme = defaults?.string(forKey: Self.themeKey).flatMap(Theme.init) ?? .dark
        backdrop = defaults?.string(forKey: Self.backdropKey).flatMap(Backdrop.init) ?? .usual
        unit = defaults?.string(forKey: Self.unitKey).flatMap(SpeedUnit.init) ?? .mph
        reflection = WebMath.clamp(defaults?.object(forKey: Self.reflectionKey) as? Double ?? SunLight.usualStrength, 0, 0.8)
        showsCompass = defaults?.object(forKey: Self.compassKey) as? Bool ?? true
        shown = drive.snapshot
        knobAngle = KnobTurn.angle(for: drive.mode)
        sun.strength = reflection
        stage.say = { [weak self] in self?.announce($0) }
        self.car.onEngine = { [weak self] in self?.take($0, at: $1) }
        if source == .car { refresh() }
    }

    private func announce(_ message: String) {
        notice = message
        noticeLeft = 3.8
        AccessibilityNotification.Announcement(message).post()
    }

    /// Changes the driving mode, which restarts the drive with that mode's own run.
    func select(_ mode: DriveMode) {
        guard mode != drive.mode else { return }
        let from = KnobTurn.angle(for: drive.mode), to = KnobTurn.angle(for: mode)
        drive.select(mode)
        carDrive.modeChanged()
        refresh()
        if source == .demo { trail = [] }
        defaults?.set(mode.rawValue, forKey: Self.modeKey)
        if reducesMotion { knobAngle = to } else {
            turn = (KnobTurn(from: from, to: to), 0)
            knobHasLanded = false
        }
        announce(mode.changeNotice)
    }

    // MARK: From the settings

    func arrange() {
        window = .drive
        stage.isArranging = true
    }

    func restart() {
        drive = DriveSimulation(mode: drive.mode)
        drive.warningSample = warningSample
        trail = []
        refresh()
    }

    /// Sets the car's distance, scores and peaks back to nothing.
    func startTrip() {
        carDrive = CarDrive()
        trail = []
        refresh()
    }

    /// Simulates a rev-matched downshift.
    func blip() {
        switch drive.startBlip() {
        case .started, .busy: break
        case .needsMovement: announce("Wait until the car is moving to try a downshift.")
        case .wouldOverRev: announce("Downshift held: the next gear would exceed the simulated redline.")
        }
    }

    private func take(_ readings: CarReadings, at time: Double) {
        guard source == .car, let shift = carDrive.take(readings, at: time) else { return }
        announce(shift.notice)
    }

    private func refresh() {
        shown = source == .demo ? drive.snapshot : carDrive.snapshot(car.latest, push: easedPush, mode: drive.mode)
        let warning = shown.warning, isMissingCar = shown.source == .car && shown.rpm == nil, isMoving = shown.speed ?? 0 > 3
        if warning != self.warning { self.warning = warning }
        if isMissingCar != self.isMissingCar { self.isMissingCar = isMissingCar }
        if isMoving != self.isMoving { self.isMoving = isMoving }
        waiting = feedsInView[...]
        if !takesTurns { deal(turns: 1) }
    }

    func feeds(_ window: ConsoleWindow) -> WindowFeeds {
        if let known = feeds[window] { return known }
        let new = WindowFeeds(self, window: window)
        feeds[window] = new
        return new
    }

    /// Only windows in view are fed, so the others can be kept ready without costing anything.
    private var feedsInView: [DialFeed] { stage.windowsInView.flatMap { feeds($0.window).all } }

    /// Hands the newest readings to the next few dials, so that all have them when this many turns are over.
    private func deal(turns: Int) {
        let count = (waiting.count + turns - 1) / turns
        waiting.prefix(count).forEach { $0.read() }
        waiting = waiting.dropFirst(count)
    }

    private func stepPush(_ dt: Double) {
        guard let next = push?() else { easedPush = nil; return }
        easedPush = easedPush ?? next
        easedPush!.ease(towards: next, seconds: dt)
        carDrive.feel(easedPush!, isMoving: isMoving)
    }

    private func stepSun(_ dt: Double) {
        guard let sky else { return }
        let now = sky()
        sun.step(dt, now: clock, sky: now, routeHeading: RouteHeading.route(for: drive.mode).heading(at: drive.time))
        isDaylight = now.isPlaceKnown && sun.tone == .day
        let light = GlassLight(sun), compass = SunCompass.Reading(sun)
        if !light.looksLike(self.light) { self.light = light }
        if !compass.looksLike(self.compass) { self.compass = compass }
    }

    private func stepKnob(_ seconds: Double) {
        guard let now = turn else { return }
        let before = now.elapsed, after = before + seconds * 1000
        knobAngle = now.path.angle(at: after)
        if now.path.landings.contains(where: { before < $0 && $0 <= after }) { click.impactOccurred() }
        if after >= now.path.landings.last! { knobHasLanded = true }
        turn = after < now.path.duration ? (now.path, after) : nil
    }

    /// Design review only.
    func show(_ sample: DriveSimulation.WarningSample?) { warningSample = sample; drive.warningSample = sample }
    /// Kept apart from `shown`, which changes 20 times a second and would keep redrawing the settings.
    private(set) var warningSample: DriveSimulation.WarningSample?

    /// For tests; the dials ask their feed.
    var text: ReadingText { ReadingText(drive: shown, unit: unit) }

    /// The simulated needles chase the readings on show, as in the web design. With the car they chase the newest message
    /// instead, up to a twentieth of a second sooner than the numbers. Without a reading they rest.
    private func needleTargets() -> (tach: Double, speed: Double, load: Double) {
        let car = source == .car ? car.latest : nil
        let rpm = car.map(CarDrive.rpm) ?? shown.rpm, mph = car.map(CarDrive.mph) ?? shown.speed
        return (rpm.map { -136 + $0 / 8000 * 272 } ?? Needle.tach.rest,
                mph.map { -132 + WebMath.round($0 * unit.perMile) / (unit == .mph ? 160 : 260) * 264 } ?? Needle.speed.rest,
                shown.load.map { -136 + $0 / 100 * 272 } ?? Needle.load.rest)
    }

    func tick(_ seconds: Double) {
        let dt = min(max(0, seconds), 0.06)
        if source == .demo { drive.step(dt) } else { stepPush(dt) }
        let target = needleTargets()
        tach.step(to: target.tach, dt: dt, feel: Needle.tach)
        speed.step(to: target.speed, dt: dt, feel: Needle.speed)
        load.step(to: target.load, dt: dt, feel: Needle.load)
        clock += max(0, seconds)
        stepSun(dt)
        stepKnob(dt)
        stage.tick(max(0, seconds))
        if notice != nil {
            noticeLeft -= seconds
            if noticeLeft <= 0 { notice = nil }
        }
        sinceRefresh += seconds
        if sinceRefresh > Self.refreshTime {
            sinceRefresh = 0
            restIfHot()
            refresh()
            if let x = shown.gx, let y = shown.gy { trail.append(CGPoint(x: x, y: y)) } else { trail = [] }
            if trail.count > Self.trailLength { trail.removeFirst() }
        }
        if reducesMotion {
            let target = needleTargets()
            tach = Needle(angle: target.tach)
            speed = Needle(angle: target.speed)
            load = Needle(angle: target.load)
        }
        tachAngle = tach.angle
        speedAngle = speed.angle
        loadAngle = load.angle
        feedsInView.forEach { $0.move() }
        if !waiting.isEmpty { deal(turns: !takesTurns ? 1 : max(1, Int((Self.refreshTime - sinceRefresh) / max(dt, 0.004)))) }
    }

    /// As fast as the newest iPhones go. A phone that is getting hot, on a sunny dash say, drops back to 60.
    private static let fastest = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120), cool = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)

    /// Four times in daylight, so that the lamps show in the sun, and twice otherwise, so that they never dazzle.
    /// Asks for a quarter more than the screen gives now, so it climbs to the full brightness in about half a second. A
    /// screen that cannot go that far is not asked for much more than it has, which would turn every colour white.
    static func lampGain(isDaylight: Bool, screen: (now: Double, most: Double)) -> Double {
        guard screen.most > 1 else { return 1 }
        return min(isDaylight ? 4 : 2, (max(1, screen.now) * 1.25 * 4).rounded(.up) / 4)
    }

    private func restIfHot() {
        let state = ProcessInfo.processInfo.thermalState, isHot = state == .serious || state == .critical, rate = isHot ? Self.cool : Self.fastest
        if let link, link.preferredFrameRateRange != rate { link.preferredFrameRateRange = rate }
        let gain = isHot ? 1 : Self.lampGain(isDaylight: isDaylight, screen: brightestGain())
        if gain != lampGain { lampGain = gain }
    }

    func start() {
        if source == .car { car.connect() }
        guard link == nil else { return }
        lastFrame = nil
        let link = CADisplayLink(target: FrameTarget(self), selector: #selector(FrameTarget.frame))
        link.preferredFrameRateRange = Self.fastest
        link.add(to: .main, forMode: .common)
        self.link = link
        takesTurns = true
    }

    func stop() {
        link?.invalidate()
        link = nil
        takesTurns = false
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
