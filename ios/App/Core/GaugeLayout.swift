import Foundation

/// Every dial that can sit in a Driving slot. Raw values match the web app's saved layout.
enum GaugeKind: String, CaseIterable, Codable {
    case speed, rpm, load, coolant, intake, fuel, battery, gforce, brake, steer, wheels, trip, rev, power

    var name: String {
        switch self {
        case .speed: "Road speed"
        case .rpm: "Engine speed"
        case .load: "Engine load"
        case .coolant: "Coolant temperature"
        case .intake: "Intake air temperature"
        case .fuel: "Fuel reserve"
        case .battery: "Battery voltage"
        case .gforce: "G force"
        case .brake: "Brake pressure"
        case .steer: "Steering and yaw"
        case .wheels: "Individual wheel speeds"
        case .trip: "Trip summary"
        case .rev: "Rev match score"
        case .power: "Estimated power and torque"
        }
    }
}

enum GaugeSlot: String, CaseIterable, Codable {
    case left, center, right
    case miniLeft = "mini-left", miniRight = "mini-right"
}

/// Which dial shows in each Driving slot, and the short list each slot turns through.
struct GaugeLayout: Equatable {
    static let deckLimit = 4
    static let standard = GaugeLayout(
        slots: [.left: .speed, .center: .rpm, .right: .gforce, .miniLeft: .trip, .miniRight: .rev],
        decks: [.left: [.speed, .coolant, .intake, .fuel], .center: [.rpm, .speed, .load], .right: [.gforce, .brake, .steer, .wheels],
                .miniLeft: [.trip, .fuel, .battery], .miniRight: [.rev, .power]])

    private(set) var slots: [GaugeSlot: GaugeKind]
    private(set) var decks: [GaugeSlot: [GaugeKind]]

    private init(slots: [GaugeSlot: GaugeKind], decks: [GaugeSlot: [GaugeKind]]) { self.slots = slots; self.decks = decks }

    /// Repairs anything missing, unknown, repeated or too long instead of rejecting the whole layout.
    init(savedSlots: [String: String]?, savedDecks: [String: [String]]?) {
        slots = [:]
        decks = [:]
        for slot in GaugeSlot.allCases {
            let kind = savedSlots?[slot.rawValue].flatMap(GaugeKind.init) ?? Self.standard.slots[slot]!
            slots[slot] = kind
            var seen = Set<GaugeKind>()
            var deck = savedDecks?[slot.rawValue].map { Array($0.compactMap(GaugeKind.init).filter { seen.insert($0).inserted }.prefix(Self.deckLimit)) } ?? Self.standard.decks[slot]!
            if !deck.contains(kind) { deck = Array(([kind] + deck).prefix(Self.deckLimit)) }
            decks[slot] = deck
        }
    }

    subscript(slot: GaugeSlot) -> GaugeKind { slots[slot]! }
    func deck(_ slot: GaugeSlot) -> [GaugeKind] { decks[slot]! }

    /// Swaps two slots along with everything they turn through.
    mutating func swap(_ a: GaugeSlot, _ b: GaugeSlot) {
        guard a != b else { return }
        (slots[a], slots[b]) = (slots[b], slots[a])
        (decks[a], decks[b]) = (decks[b], decks[a])
    }

    mutating func place(_ kind: GaugeKind, in slot: GaugeSlot) {
        self = GaugeLayout(savedSlots: Self.names(slots.merging([slot: kind]) { $1 }), savedDecks: savedDecks)
    }

    /// Adds a dial to the ones a slot turns through, or takes it out. A slot keeps between one and four.
    mutating func toggle(_ kind: GaugeKind, in slot: GaugeSlot) {
        var deck = deck(slot)
        if let index = deck.firstIndex(of: kind) {
            guard deck.count > 1 else { return }
            deck.remove(at: index)
            if self[slot] == kind { slots[slot] = deck[0] }
        } else {
            guard deck.count < Self.deckLimit else { return }
            deck.append(kind)
        }
        decks[slot] = deck
    }

    mutating func turn(_ slot: GaugeSlot, by direction: Int) {
        guard direction != 0 else { return }
        let deck = deck(slot), index = deck.firstIndex(of: self[slot]) ?? 0
        slots[slot] = deck[(index + direction.signum() + deck.count) % deck.count]
    }

    var savedSlots: [String: String] { Self.names(slots) }
    var savedDecks: [String: [String]] { Dictionary(uniqueKeysWithValues: decks.map { ($0.rawValue, $1.map(\.rawValue)) }) }
    private static func names(_ slots: [GaugeSlot: GaugeKind]) -> [String: String] {
        Dictionary(uniqueKeysWithValues: slots.map { ($0.rawValue, $1.rawValue) })
    }
}

/// Touch rules shared by every dial, in canvas points and milliseconds.
enum GaugeGesture {
    static func swipe(dx: Double, dy: Double) -> Int { abs(dx) >= 24 && abs(dx) > abs(dy) * 1.25 ? (dx < 0 ? 1 : -1) : 0 }
    static func isHold(dx: Double, dy: Double, milliseconds: Double) -> Bool { milliseconds >= 400 && hypot(dx, dy) <= 8 }
    /// A swipe across the dash: 40 points, or a shorter quick flick.
    static func windowSwipe(dx: Double, dy: Double, milliseconds: Double) -> Int {
        guard milliseconds >= 0 else { return 0 }
        let x = abs(dx), isFlick = x >= 24 && milliseconds <= 220 && x / max(milliseconds, 1) >= 0.25
        return x > abs(dy) * 1.25 && (x >= 40 || isFlick) ? (dx < 0 ? 1 : -1) : 0
    }
    static func isTap(dx: Double, dy: Double) -> Bool { hypot(dx, dy) <= 10 }
}
