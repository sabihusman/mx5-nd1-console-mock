import Foundation

/// The conversation with the OBDLink adapter, without any Bluetooth. It only ever listens: the adapter is told not to
/// acknowledge the car's messages, and no command here sends anything to the car.
///
/// Commands are from the maker's OBDLink Family Reference and Programming Manual, revision F.
struct AdapterSession {
    enum Event: Equatable { case send(String), message(CarMessage), listening, failed(String) }
    private enum Phase: Equatable { case idle, waking, settingUp(Int), listening, pausing, stopping }

    /// Protocol 31 is raw CAN at 500 kbit/s. The ordinary diagnostic protocol (ATSP6) can alter raw messages.
    /// ATCF and ATCM open the first of the adapter's two filters; the pass filters then choose the messages.
    static let setup = ["ATZ", "ATE0", "ATL0", "ATS0", "ATH1", "STP 31", "STCMM 0", "ATCF 000", "ATCM 000", "STFAC"]
        + CarSignal.allCases.map { String(format: "STFPA %03X,7FF", $0.rawValue) }
    static let listen = "STM"
    private static let attempts = 3

    private(set) var check = LinkCheck()
    private var phase = Phase.idle
    private var line = "", reply = "", deadline = Double.infinity, failures = 0

    var isListening: Bool { phase == .listening }
    var isIdle: Bool { phase == .idle }

    /// The adapter may still be listening from last time, and any character stops that. A space does nothing otherwise,
    /// while a carriage return would repeat the last command.
    mutating func start(at now: Double) -> [Event] {
        check = LinkCheck()
        failures = 0
        return wake(at: now)
    }

    /// Stops the car's messages so the adapter can go to sleep. `isIdle` turns true once it has.
    mutating func stop(at now: Double) -> [Event] {
        guard phase != .idle, phase != .stopping else { return [] }
        (phase, deadline) = (.stopping, now + 1)
        return [.send(" ")]
    }

    mutating func receive(_ data: Data, at now: Double) -> [Event] {
        var events: [Event] = []
        for byte in data {
            switch byte {
            case 0, 0x0A: break
            case 0x0D: events += endLine(at: now)
            case UInt8(ascii: ">"): events += endLine(at: now) + prompt(at: now)
            default: line.unicodeScalars.append(UnicodeScalar(byte))
            }
        }
        return events
    }

    /// Call a few times a second, to notice silence.
    mutating func tick(at now: Double) -> [Event] {
        guard now >= deadline else { return [] }
        switch phase {
        case .idle, .listening: return []
        case .stopping:
            (phase, deadline) = (.idle, .infinity)
            return []
        case .waking: return step(0, at: now)
        case .pausing: return resume(at: now)
        case .settingUp: return retry("The adapter stopped answering.", at: now)
        }
    }

    private mutating func wake(at now: Double) -> [Event] {
        (phase, deadline, line, reply) = (.waking, now + 0.6, "", "")
        return [.send(" ")]
    }

    private mutating func step(_ i: Int, at now: Double) -> [Event] {
        guard i < Self.setup.count else { return resume(at: now) + [.listening] }
        (phase, deadline, reply) = (.settingUp(i), now + (i == 0 ? 5 : 2), "")
        return [.send(Self.setup[i] + "\r")]
    }

    private mutating func resume(at now: Double) -> [Event] {
        (phase, deadline, reply) = (.listening, .infinity, "")
        return [.send(Self.listen + "\r")]
    }

    private mutating func retry(_ reason: String, at now: Double) -> [Event] {
        failures += 1
        guard failures < Self.attempts else {
            (phase, deadline) = (.idle, .infinity)
            return [.failed(reason)]
        }
        return wake(at: now)
    }

    private mutating func endLine(at now: Double) -> [Event] {
        defer { line = "" }
        guard !line.isEmpty else { return [] }
        guard phase == .listening else { reply += line + "\n"; return [] }
        guard let message = CarMessage(line: line) else {
            if line == Self.listen { return [] }
            reply = line
            // The prompt that follows says why listening ended; anything else is a damaged message.
            if !Self.endings.contains(where: line.contains) { check.damaged += 1 }
            return []
        }
        check.take(message, at: now)
        return [.message(message)]
    }

    private static let endings = ["BUFFER FULL", "STOPPED", "CAN ERROR", "NO DATA", "LV RESET", "?"]

    /// The adapter has finished with the last command.
    private mutating func prompt(at now: Double) -> [Event] {
        switch phase {
        case .idle, .pausing: return []
        case .stopping:
            (phase, deadline) = (.idle, .infinity)
            return []
        case .waking: return step(0, at: now)
        case .settingUp(let i):
            // A reset prints the adapter's name; every other command must be accepted.
            guard i == 0 || reply.contains("OK") else { return retry("The adapter did not accept \(Self.setup[i]).", at: now) }
            return step(i + 1, at: now)
        case .listening:
            if reply.contains("BUFFER FULL") { check.overflows += 1; return resume(at: now) }
            if reply.contains("LV RESET") { return wake(at: now) } // it restarted, so it has forgotten its settings
            if reply.contains("?") { return retry("The adapter did not accept \(Self.listen).", at: now) }
            check.interruptions += 1
            (phase, deadline) = (.pausing, now + 0.5)
            return []
        }
    }
}
