import SwiftUI
import UIKit

/// Everything a finger can do to the dials: turn them, enlarge them, swap them and change window.
@MainActor @Observable
final class DialStage {
    /// Setting this jumps straight there; `go(by:)` slides.
    var window = ConsoleWindow.drive { didSet { if window != oldValue { reset(); rest() } } }
    /// How far the window in view sits from its place, in window widths. Positive is to the right.
    private(set) var shift = 0.0
    private(set) var layout: GaugeLayout
    private(set) var roll: DialRoll?
    private(set) var detail: DialDetail?
    /// The dial being carried, and how far.
    private(set) var lift: (slot: GaugeSlot, offset: CGSize, target: GaugeSlot?)?
    /// Two dials flying to each other's places.
    private(set) var swap: (a: GaugeSlot, b: GaugeSlot, elapsed: Double)?

    /// Dials lift at the first touch, without holding, until this is turned off or the window changes.
    var isArranging = false

    @ObservationIgnored var reducesMotion = false
    @ObservationIgnored var say: (String) -> Void = { _ in }
    @ObservationIgnored private var press: Press?
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored private let thud = UIImpactFeedbackGenerator(style: .medium)

    /// The sliding window's speed in window widths a second, or nil while it is at rest or under the finger.
    @ObservationIgnored private var slideSpeed: Double?

    static let swapSeconds = 0.42
    /// How firmly a sliding window is drawn to its place. Lower is slower and heavier.
    static let slidePull = 8.5
    /// The web app's name and format for the saved layout.
    private static let layoutKey = "mx5-study-layout-v2"
    private struct SavedLayout: Codable { var slots: [String: String]?; var choices: [String: [String]]? }

    init(layout: GaugeLayout?, defaults: UserDefaults?) {
        self.defaults = defaults
        let saved = defaults?.string(forKey: Self.layoutKey).flatMap { try? JSONDecoder().decode(SavedLayout.self, from: Data($0.utf8)) }
        self.layout = layout ?? GaugeLayout(savedSlots: saved?.slots, savedDecks: saved?.choices)
    }

    private func save() {
        guard let defaults, let data = try? JSONEncoder().encode(SavedLayout(slots: layout.savedSlots, choices: layout.savedDecks)) else { return }
        defaults.set(String(decoding: data, as: UTF8.self), forKey: Self.layoutKey)
    }

    private func reset() { press = nil; roll = nil; lift = nil; swap = nil; detail = nil; isArranging = false }

    // MARK: Touches, in design pixels and seconds

    private struct Press {
        enum Mode { case undecided, turning, carrying, paging, ignored }
        let start: CGPoint, began: TimeInterval, spot: DialSpot?
        var mode = Mode.undecided, held = 0.0, isStill = true, mayTap = true
        var last: (along: Double, time: TimeInterval)?
        var velocity = 0.0
        /// Where the finger and the window were when a window swipe began.
        var page: (dx: Double, shift: Double)?
        var slot: GaugeSlot? { if case .slot(let slot)? = spot?.id { slot } else { nil } }
    }

    func touchBegan(at point: CGPoint, time: TimeInterval) {
        guard detail == nil else { return }
        // Dials cannot be touched until they have all but stopped, but another swipe can begin.
        press = Press(start: point, began: time, spot: abs(shift) < 0.02 ? DialSpot.hit(point, in: window) : nil)
        if isArranging { pickUp() }
    }

    func touchMoved(to point: CGPoint, time: TimeInterval) {
        guard var p = press else { return }
        defer { press = p }
        let dx = point.x - p.start.x, dy = point.y - p.start.y
        if hypot(dx, dy) > 8 { p.isStill = false }
        if !GaugeGesture.isTap(dx: dx, dy: dy) { p.mayTap = false }
        if p.mode == .undecided {
            if abs(dy) > 12, abs(dy) > abs(dx) * 1.25 { p.mode = .ignored }
            else if abs(dx) >= 12, abs(dx) > abs(dy) * 1.25 { p.mode = p.slot == nil ? .paging : .turning }
        }
        switch p.mode {
        case .turning:
            if let last = p.last { p.velocity = (dx - last.along) / max(1, (time - last.time) * 1000) }
            p.last = (dx, time)
            if !reducesMotion { turn(p.slot!, along: dx) }
        case .paging:
            guard !reducesMotion else { break }
            if p.page == nil { p.page = (dx, shift); slideSpeed = nil }
            if let last = p.last { p.velocity = (dx - last.along) / max(1, (time - last.time) * 1000) }
            p.last = (dx, time)
            shift = WebMath.clamp(p.page!.shift + (dx - p.page!.dx) / DesignCanvas.size.width, -1, 1)
        case .carrying:
            let under = DialSpot.hit(point, in: window).flatMap { spot -> GaugeSlot? in if case .slot(let s) = spot.id, s != p.slot { s } else { nil } }
            lift = (p.slot!, CGSize(width: dx, height: dy), under)
        default: break
        }
    }

    func touchEnded(at point: CGPoint, time: TimeInterval) {
        // Letting go is not a movement: it would wipe out the finger's speed.
        if press?.mode != .turning, press?.mode != .paging { touchMoved(to: point, time: time) }
        guard let p = press else { return }
        defer { press = nil }
        let dx = point.x - p.start.x, dy = point.y - p.start.y
        switch p.mode {
        case .undecided: if p.mayTap, let spot = p.spot { open(spot) }
        case .turning:
            if reducesMotion { if abs(dx) >= 24 { turnOnce(p.slot!, by: dx < 0 ? 1 : -1) } }
            // A finger that paused before letting go is not a flick.
            else if roll?.isSettling == false { roll?.release(velocity: time - (p.last?.time ?? 0) < 0.09 ? p.velocity : 0) }
        case .carrying: drop()
        case .paging:
            let way = GaugeGesture.windowSwipe(dx: dx, dy: dy, milliseconds: (time - p.began) * 1000)
            // The window keeps the finger's speed, unless the finger paused before letting go.
            let speed = time - (p.last?.time ?? 0) < 0.09 ? p.velocity * 1000 / DesignCanvas.size.width : 0
            if way != 0 { go(by: way > 0 ? 1 : -1, speed: speed) } else { settle(from: shift, speed: speed) }
        case .ignored: break
        }
    }

    /// A second finger, a system gesture or a call: put everything back.
    func touchCancelled() {
        press = nil
        lift = nil
        if roll?.isSettling == false { roll?.settle(on: 0) }
        if slideSpeed == nil { settle(from: shift, speed: 0) }
    }

    // MARK: Changing window

    /// Slides to the next window (1) or the previous one (-1), carrying on from any slide under way.
    func go(by way: Int, speed: Double? = nil) {
        let from = shift + Double(way), speed = speed ?? slideSpeed ?? 0
        window = window.moved(by: way)
        settle(from: from, speed: speed)
    }

    private func settle(from start: Double, speed: Double) {
        guard start != 0, !reducesMotion else { return rest() }
        shift = start
        // Any faster and the window would shoot past its place.
        let limit = Self.slidePull * abs(start)
        slideSpeed = start > 0 ? max(speed, -limit) : min(speed, limit)
    }

    private func rest() { shift = 0; slideSpeed = nil }

    /// A heavy window on a damped spring: it gathers speed, glides, and settles without a bounce.
    private func slide(_ dt: Double) {
        guard let speed = slideSpeed else { return }
        let pull = Self.slidePull, push = speed + pull * shift, fade = exp(-pull * dt)
        shift = (shift + push * dt) * fade
        slideSpeed = (speed - pull * push * dt) * fade
        // Within half a point of its place and all but still.
        if abs(shift) < 0.0006, abs(slideSpeed!) < 0.02 { rest() }
    }

    /// The windows at least partly in view, and how far each is from its place.
    var windowsInView: [(window: ConsoleWindow, shift: Double)] {
        (Int((-shift).rounded(.down))...Int((-shift).rounded(.up))).map { (window.moved(by: $0), shift + Double($0)) }
    }

    // MARK: Turning a dial

    private func turn(_ slot: GaugeSlot, along: Double) {
        guard along != 0 else { return }
        if roll?.isSettling == true {
            if roll?.slot == slot { return }
            finishRoll()
        }
        let way = along < 0 ? 1 : -1
        if roll?.slot != slot || roll?.direction != way {
            var next = layout
            next.turn(slot, by: way)
            guard next[slot] != layout[slot] else { roll = nil; return }
            let spot = DialSpot.slot(slot)
            roll = DialRoll(slot: slot, direction: way, from: layout[slot], to: next[slot], size: spot.d - 2 * spot.rim)
        }
        roll?.drag(along: along)
    }

    private func finishRoll() {
        guard let done = roll else { return }
        roll = nil
        if done.isSettling, done.turns { turnOnce(done.slot, by: done.direction) }
    }

    // MARK: Changes from the settings

    func place(_ kind: GaugeKind, in slot: GaugeSlot) { change { $0.place(kind, in: slot) } }
    func toggle(_ kind: GaugeKind, in slot: GaugeSlot) { change { $0.toggle(kind, in: slot) } }
    func restoreLayout() {
        change { $0 = .standard }
        say("Default gauge positions and swipe choices restored.")
    }
    /// For VoiceOver, which cannot drag.
    func swapStacks(_ a: GaugeSlot, _ b: GaugeSlot) {
        change { $0.swap(a, b) }
        say("Gauge stacks swapped. Each fits its new position.")
    }
    private func change(_ edit: (inout GaugeLayout) -> Void) {
        reset()
        edit(&layout)
        save()
    }

    func turnOnce(_ slot: GaugeSlot, by way: Int) {
        layout.turn(slot, by: way)
        save()
        AccessibilityNotification.Announcement("\(layout[slot].name) selected").post()
    }

    // MARK: Enlarging

    func open(_ spot: DialSpot) {
        guard detail == nil else { return }
        finishRoll()
        swap = nil
        detail = DialDetail(source: spot)
        if reducesMotion { detail?.skipToOpen() }
    }

    func close() { if reducesMotion { detail = nil } else { detail?.close() } }

    // MARK: Swapping

    private func pickUp() {
        guard let slot = press?.slot else { return }
        finishRoll()
        swap = nil
        press?.mode = .carrying
        press?.mayTap = false
        lift = (slot, .zero, nil)
        thud.impactOccurred()
    }

    private func drop() {
        guard let carried = lift else { return }
        lift = nil
        if isArranging, press?.isStill == true { return }
        guard let target = carried.target else { return say("Layout unchanged. Drop onto another dial.") }
        layout.swap(carried.slot, target)
        save()
        if !reducesMotion { swap = (carried.slot, target, 0) }
        thud.impactOccurred()
        say("Gauge stacks swapped. Each fits its new position.")
    }

    /// Where a dial is on its flight from its old place: offset in design pixels, and scale.
    func flight(of slot: GaugeSlot) -> (offset: CGSize, scale: Double)? {
        guard let swap, slot == swap.a || slot == swap.b else { return nil }
        let from = DialSpot.slot(slot == swap.a ? swap.b : swap.a), to = DialSpot.slot(slot)
        let left = 1 - KnobTurn.ease(swap.elapsed / Self.swapSeconds, (0.2, 0.7, 0.25, 1))
        return (CGSize(width: (from.centre.x - to.centre.x) * left, height: (from.centre.y - to.centre.y) * left), 1 + (from.width / to.width - 1) * left)
    }

    // MARK: Clock

    func tick(_ seconds: Double) {
        if let p = press, p.mode == .undecided, p.isStill, p.slot != nil {
            press?.held += seconds
            if p.held + seconds >= 0.41 { pickUp() }
        }
        if roll != nil {
            roll?.step(seconds)
            if roll?.hasArrived == true { finishRoll() }
        }
        // A slow frame while the new window is first drawn must not swallow the slide.
        slide(min(seconds, 1.0 / 30))
        if let now = swap { swap = now.elapsed + seconds < Self.swapSeconds ? (now.a, now.b, now.elapsed + seconds) : nil }
        if detail != nil {
            detail?.step(seconds, stays: UIAccessibility.isVoiceOverRunning)
            if detail?.isDone == true || detail?.closing != nil && reducesMotion { detail = nil }
        }
    }
}

/// Receives touches for the dials and the empty dash. Buttons sit above it.
struct TouchSurface: UIViewRepresentable {
    let stage: DialStage
    let px: CGFloat
    /// The design's top left corner on this view.
    let origin: CGPoint

    func makeUIView(context: Context) -> Surface { Surface() }
    func updateUIView(_ view: Surface, context: Context) { view.stage = stage; view.px = px; view.origin = origin }

    final class Surface: UIView {
        var stage: DialStage?
        var px: CGFloat = 1
        var origin = CGPoint.zero
        private var finger: UITouch?

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = true
        }
        required init?(coder: NSCoder) { nil }

        private func point(_ touch: UITouch) -> CGPoint {
            let p = touch.location(in: self)
            return CGPoint(x: (p.x - origin.x) / px, y: (p.y - origin.y) / px)
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard finger == nil, touches.count == 1, let touch = touches.first else {
                finger = nil
                stage?.touchCancelled()
                return
            }
            finger = touch
            stage?.touchBegan(at: point(touch), time: touch.timestamp)
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let finger, touches.contains(finger) else { return }
            stage?.touchMoved(to: point(finger), time: finger.timestamp)
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let finger, touches.contains(finger) else { return }
            self.finger = nil
            stage?.touchEnded(at: point(finger), time: finger.timestamp)
        }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard let finger, touches.contains(finger) else { return }
            self.finger = nil
            stage?.touchCancelled()
        }
    }
}
