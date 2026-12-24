#if DEBUG
import Foundation

/// Behaves like an OBDLink CX plugged into an idling car, for tests and the simulator. All its values are made up.
struct PretendAdapter {
    /// Bytes a second that Bluetooth can carry; the adapter overflows when it falls too far behind.
    var capacity = Double.infinity
    var carIsOn = true
    /// Drives `PretendCar`'s route instead of holding 65 km/h.
    var isDriving = false
    /// Commands to refuse, as an adapter with other firmware might.
    var refuses: Set<String> = []
    private(set) var log: [String] = []
    private(set) var isMonitoring = false
    private var typed = "", waiting = "", last = "", passes: Set<Int> = [], opened = 0.0
    private(set) var clock = 0.0
    private var due: [CarSignal: Double] = [:]

    init(isDriving: Bool = false) { self.isDriving = isDriving }

    /// What the adapter prints at once.
    mutating func receive(_ text: String) -> String {
        var out = ""
        for character in text {
            if isMonitoring {
                isMonitoring = false
                waiting = ""
                out += "STOPPED\r\r>"
            } else if character == "\r" {
                let command = typed.trimmingCharacters(in: .whitespaces)
                typed = ""
                out += run(command.isEmpty ? last : command)
            } else { typed.append(character) }
        }
        return out
    }

    private mutating func run(_ command: String) -> String {
        log.append(command)
        last = command
        if refuses.contains(command) { return "?\r\r>" }
        switch command {
        case "ATZ":
            passes = []
            return "ATZ\r\r\rELM327 v1.4b\r\r>"
        case "STM":
            isMonitoring = true
            due = [:]
            return ""
        case "STFAC": passes = []
        case _ where command.hasPrefix("STFPA "):
            guard let id = Int(command.dropFirst(6).prefix(3), radix: 16) else { return "?\r\r>" }
            passes.insert(id)
        case _ where command.hasPrefix("AT") || command.hasPrefix("STP ") || command.hasPrefix("STCMM "): break
        default: return "?\r\r>"
        }
        return "OK\r\r>"
    }

    /// Lets time pass, and returns what Bluetooth delivers meanwhile.
    mutating func advance(_ seconds: Double) -> String {
        clock += seconds
        guard isMonitoring else { return "" }
        if carIsOn {
            for signal in CarSignal.allCases where passes.contains(signal.rawValue) {
                let every = 1 / (signal.usualRate ?? 50)
                var next = due[signal] ?? clock
                while next <= clock {
                    waiting += line(signal, at: next)
                    next += every
                }
                due[signal] = next
            }
        }
        let room = capacity * seconds
        if waiting.count > 4096, Double(waiting.count) > room {
            isMonitoring = false
            defer { waiting = "" }
            return waiting.prefix(Int(room)) + "BUFFER FULL\r\r>"
        }
        let sent = waiting.prefix(room.isFinite ? Int(room) : waiting.count)
        waiting.removeFirst(sent.count)
        return String(sent)
    }

    func line(_ signal: CarSignal, at time: Double) -> String {
        if isDriving { return Self.line(signal, PretendCar(at: time).bytes(signal)) }
        let rpm = Int(3000 + 600 * sin(time)) * 4, kmh = 6500
        let bytes: [Int] = switch signal {
        case .engine: [rpm >> 8, rpm & 255, kmh >> 8, kmh & 255, 0x32, 0, 0, 0]
        case .clutchSwitch: [0, 0, 0, 1, 0, 0, 0, 0]
        case .clutch: [0, 0, 0, 0, 0x0E, 0x64, 0, 0]
        case .brake: [0, 0, 0, 0, 0x99, 0, 0, 0]
        case .steering: [0x3E, 0x80, 0, 0, 0, 0, 0, 0]
        case .gear: [0x63, 0, 3 << 1, 0, 0, 0, 30, 0]
        case .gearRatio: [0, 0, 0, 0, 1 << 3, 0, 0x07, 0x08]
        case .wheels: [0x40, 0x74, 0x40, 0x74, 0x40, 0x74, 0x40, 0x74]
        case .coolant: [131, 0, 0, 0, 0, 0, 0, 0]
        case .fuel: [0x40, 0, 0, 0, 0, 0, 0, 0]
        case .intake: [0, 0, 0, 0, 65, 0, 0, 0]
        }
        return Self.line(signal, bytes)
    }

    private static func line(_ signal: CarSignal, _ bytes: [Int]) -> String {
        return String(format: "%03X", signal.rawValue) + bytes.map { String(format: "%02X", $0) }.joined() + "\r"
    }
}

/// Runs the pretend adapter in real time, so the pages can be tried in the simulator. It has a queue of its own,
/// like the real link.
final class PretendPipe: AdapterPipe {
    var onEvent: ((PipeEvent) -> Void)?
    private let queue = DispatchQueue(label: "com.sabihusman.mx5console.pretend", qos: .userInteractive)
    private var adapter = PretendAdapter(isDriving: true), timer: DispatchSourceTimer?, before = uptime()

    func open() {
        report(.searching)
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: 0.03)
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            let time = uptime(), text = adapter.advance(time - before)
            before = time
            if !text.isEmpty { report(.received(Data(text.utf8), at: time)) }
        }
        timer.resume()
        self.timer = timer
        queue.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.report(.ready) }
    }
    func send(_ text: String) {
        queue.async { [self] in
            let answer = adapter.receive(text)
            if !answer.isEmpty { report(.received(Data(answer.utf8), at: uptime())) }
        }
    }
    func close() { timer?.cancel() }
    private func report(_ event: PipeEvent) { DispatchQueue.main.async { [weak self] in self?.onEvent?(event) } }
}
#endif
