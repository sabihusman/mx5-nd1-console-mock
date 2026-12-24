import Foundation
import Observation

/// Connects to the car through the adapter and keeps the latest readings. The gauges do not use them yet.
@MainActor @Observable
final class CarLink {
    enum Status: Equatable {
        case off, searching, connecting, settingUp, listening
        case bluetoothOff, notAllowed, notPaired, failed(String)
    }

    private(set) var status = Status.off
    /// What the page shows, refreshed about four times a second; the car sends far more often.
    private(set) var shown = CarReadings()
    private(set) var check = LinkCheck()
    /// No message for three seconds although the adapter is listening.
    private(set) var isQuiet = false
    var isOn: Bool { status != .off }

    @ObservationIgnored private(set) var readings = CarReadings()
    @ObservationIgnored private var session = AdapterSession()
    @ObservationIgnored private var pipe: AdapterPipe?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var lastMessage = 0.0
    @ObservationIgnored private var isPaused = false
    @ObservationIgnored private var closes = false
    @ObservationIgnored private let makePipe: () -> AdapterPipe
    @ObservationIgnored private let now: () -> Double

    /// The pipe is only made on connecting, so iOS does not ask about Bluetooth before then.
    init(now: @escaping () -> Double = uptime, pipe: @escaping () -> AdapterPipe = CarLink.usualPipe) {
        self.now = now
        makePipe = pipe
    }

    nonisolated static func usualPipe() -> AdapterPipe {
        #if DEBUG
        // `-MX5Car pretend` connects to a pretend adapter, since the simulator has no Bluetooth.
        if UserDefaults.standard.string(forKey: "MX5Car") == "pretend" { return PretendPipe() }
        #endif
        return CXBluetooth()
    }

    func connect() {
        if closes { shut() }
        guard pipe == nil else { return }
        isPaused = false
        (readings, shown, check, isQuiet) = (CarReadings(), CarReadings(), LinkCheck(), false)
        status = .searching
        let pipe = makePipe()
        self.pipe = pipe
        pipe.onEvent = { [weak self] event in MainActor.assumeIsolated { self?.take(event) } }
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        RunLoop.main.add(timer, forMode: .common) // also while a page scrolls
        self.timer = timer
        pipe.open()
    }

    /// Tells the adapter to stop first, so it can go to sleep, then lets go of it.
    func disconnect() {
        isPaused = false
        letGo()
    }

    /// Leaving the app lets go of the adapter; coming back connects again.
    func pause() {
        guard isOn else { return }
        letGo()
        isPaused = true
    }
    func resume() { if isPaused { connect() } }

    private func letGo() {
        guard pipe != nil, !closes else { return }
        status = .off
        closes = true
        run(session.stop(at: now()))
        if session.isIdle { shut() }
    }

    private func shut() {
        pipe?.onEvent = nil
        pipe?.close()
        timer?.invalidate()
        (pipe, timer, closes, session) = (nil, nil, false, AdapterSession())
    }

    func tick() {
        let time = now()
        run(session.tick(at: time))
        if closes { return session.isIdle ? shut() : () }
        guard status == .listening else { return }
        shown = readings
        check = session.check
        isQuiet = time - lastMessage > 3
    }

    private func take(_ event: PipeEvent) {
        if case .received(let data, let time) = event {
            run(session.receive(data, at: time))
            if closes, session.isIdle { shut() }
            return
        }
        guard !closes else { return event == .lost ? shut() : () }
        switch event {
        case .searching: status = .searching
        case .connecting: status = .connecting
        case .ready:
            status = .settingUp
            run(session.start(at: now()))
        case .lost:
            session = AdapterSession()
            status = .searching
        case .bluetoothOff: status = .bluetoothOff
        case .notAllowed: status = .notAllowed
        case .notPaired: status = .notPaired
        case .received: break
        }
    }

    private func run(_ events: [AdapterSession.Event]) {
        for event in events {
            switch event {
            case .send(let text): pipe?.send(text)
            case .message(let message):
                lastMessage = now()
                readings.take(message)
            case .listening:
                lastMessage = now()
                status = .listening
            case .failed(let reason): status = .failed(reason)
            }
        }
    }
}
