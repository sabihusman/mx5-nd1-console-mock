/// One message the car broadcast, as the adapter prints it: three hex digits of ID, then up to eight bytes.
struct CarMessage: Equatable {
    let id: Int
    let data: [UInt8]

    init(id: Int, data: [UInt8]) { (self.id, self.data) = (id, data) }

    /// Nil for anything that is not a whole message, such as a line cut short.
    init?(line: String) {
        let digits = line.utf8.compactMap { Character(UnicodeScalar($0)).hexDigitValue }
        guard digits.count == line.utf8.count, digits.count >= 5, digits.count <= 19, digits.count % 2 == 1 else { return nil }
        id = digits[0] << 8 | digits[1] << 4 | digits[2]
        data = stride(from: 3, to: digits.count, by: 2).map { UInt8(digits[$0] << 4 | digits[$0 + 1]) }
    }

    /// Two bytes, most significant first.
    func word(_ i: Int) -> Int { Int(data[i]) << 8 | Int(data[i + 1]) }
}

/// The messages the app listens for. Everything else, including 0x40A with the car's VIN, is filtered out in the adapter.
enum CarSignal: Int, CaseIterable {
    case clutchSwitch = 0x050, brake = 0x078, steering = 0x086, gear = 0x0FD, gearRatio = 0x165, clutch = 0x166
    case engine = 0x202, wheels = 0x215, coolant = 0x420, fuel = 0x43F, intake = 0x4FA

    var name: String {
        switch self {
        case .clutchSwitch: "Clutch switch"
        case .brake: "Brake and yaw"
        case .steering: "Steering"
        case .gear: "Gear and manifold pressure"
        case .gearRatio: "Gear ratio"
        case .clutch: "Clutch position and barometer"
        case .engine: "RPM, speed, accelerator"
        case .wheels: "Wheel speeds"
        case .coolant: "Coolant"
        case .fuel: "Fuel"
        case .intake: "Intake air"
        }
    }

    /// Times a second on a 2020-2021 car. The 2016 car may differ, and nobody has published the clutch position's rate.
    var usualRate: Double? {
        switch self {
        case .engine, .gearRatio, .wheels: 100
        case .steering: 83
        case .brake, .gear: 50
        case .fuel: 20
        case .clutchSwitch, .coolant, .intake: 10
        case .clutch: nil
        }
    }

    /// Seconds without a new message before its readings count as lost.
    var patience: Double {
        switch self {
        case .coolant, .intake, .fuel: 5
        default: 1
        }
    }
}
