/// Measures how well the adapter keeps up, from when the first message arrives.
struct LinkCheck: Equatable {
    /// Messages of each kind so far.
    private(set) var counts: [CarSignal: Int] = [:]
    /// The longest wait between two engine messages, which the car sends every 0.01 seconds.
    private(set) var longestPause = 0.0
    private(set) var started: Double?
    private(set) var latest: Double?
    /// Lines that arrived incomplete.
    var damaged = 0
    /// Times the adapter ran out of room because Bluetooth was too slow, and lost messages.
    var overflows = 0
    /// Times the adapter stopped listening for another reason, such as the car being switched off.
    var interruptions = 0
    private var lastEngine: Double?

    mutating func take(_ message: CarMessage, at now: Double) {
        guard let signal = CarSignal(rawValue: message.id) else { return }
        if started == nil { started = now }
        latest = now
        counts[signal, default: 0] += 1
        if signal == .engine {
            if let lastEngine { longestPause = max(longestPause, now - lastEngine) }
            lastEngine = now
        }
    }

    var seconds: Double { (latest ?? 0) - (started ?? 0) }
    func rate(_ signal: CarSignal) -> Double { seconds >= 1 ? Double(counts[signal] ?? 0) / seconds : 0 }

    enum Verdict: Equatable { case waiting, measuring, good, struggling }
    /// Judged after 20 seconds on the engine messages, whose rate is the best known.
    var verdict: Verdict {
        guard started != nil else { return .waiting }
        guard seconds >= 20 else { return .measuring }
        let keepsUp = rate(.engine) >= 90 && longestPause <= 0.15
        return keepsUp && overflows == 0 && damaged == 0 && interruptions == 0 ? .good : .struggling
    }
}
