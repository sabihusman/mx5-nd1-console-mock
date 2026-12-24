/// What the car last said. Nothing here has been checked on the 2016 car yet.
///
/// Formulas: github.com/gitgc/mx5-miata-nd2-obd-can (MIT; 2020-2021 cars), and for `gear`, `clutchState`, `isNeutral`,
/// `brake` in bar and `barometer` github.com/takakka/CAN_DBC_MAZDA_MX-5_2015 (CC BY 4.0; a 2015 car).
struct CarReadings: Equatable {
    var rpm: Double?
    /// km/h, like the wheel speeds.
    var speed: Double?
    /// Percent.
    var accelerator: Double?
    /// Bar. The zero point and scale are provisional.
    var brake: Double?
    /// Degrees a second. The scale is provisional.
    var yaw: Double?
    /// Degrees, positive to the right.
    var steering: Double?
    var clutchSwitch: Bool?
    /// Raw: on a 2015 car 0 looked like released, 62 part way and 187 deeply pressed.
    var clutchState: Int?
    var gear: Int?
    /// The gear worked out from the ratio, which cannot tell first from neutral.
    var ratioGear: Int?
    var isNeutral: Bool?
    /// kPa.
    var manifold: Double?, barometer: Double?
    var wheels: [Double]?
    /// °C.
    var coolant: Double?, intake: Double?
    /// Percent. Not yet compared with a running engine.
    var fuel: Double?
    /// When each message last came.
    private var heard: [CarSignal: Double] = [:]

    /// Without whatever the car has stopped sending, so that an old number never looks like a new one.
    func fresh(at now: Double) -> CarReadings {
        var fresh = self
        for (signal, time) in heard where now - time > signal.patience { fresh.forget(signal) }
        return fresh
    }

    private mutating func forget(_ signal: CarSignal) {
        heard[signal] = nil
        switch signal {
        case .engine: (rpm, speed, accelerator) = (nil, nil, nil)
        case .brake: (brake, yaw) = (nil, nil)
        case .steering: steering = nil
        case .clutchSwitch: clutchSwitch = nil
        case .clutch: (clutchState, barometer) = (nil, nil)
        case .gear: (gear, manifold) = (nil, nil)
        case .gearRatio: (ratioGear, isNeutral) = (nil, nil)
        case .wheels: wheels = nil
        case .coolant: coolant = nil
        case .intake: intake = nil
        case .fuel: fuel = nil
        }
    }

    mutating func take(_ message: CarMessage, at now: Double = 0) {
        guard message.data.count == 8, let signal = CarSignal(rawValue: message.id) else { return }
        heard[signal] = now
        let d = message.data.map(Int.init), word = message.word
        switch signal {
        case .engine:
            rpm = Double(word(0)) / 4
            speed = Double(word(2)) / 100
            accelerator = Double(word(4)) / 640
        case .brake:
            brake = max(0, Double((d[3] & 0x0F) << 16 | d[4] << 8 | d[5]) / 1000 - 40)
            let raw = d[2] << 3 | d[3] >> 5
            yaw = Double(raw >= 1024 ? raw - 2048 : raw) / 10
        case .steering: steering = Double(16000 - word(0)) / 10
        case .clutchSwitch: clutchSwitch = d[3] & 2 != 0
        case .clutch:
            clutchState = d[0]
            barometer = Double((d[4] & 0x0F) << 8 | d[5]) / 10 - 267
        case .gear:
            let raw = d[2] >> 1 & 7
            gear = (1...6).contains(raw) ? raw : nil
            manifold = Double(d[6])
        case .gearRatio:
            ratioGear = 7 - [800, 1100, 1400, 1800, 2500, 4000].filter { word(6) > $0 }.count
            if ratioGear == 7 { ratioGear = nil }
            isNeutral = d[4] >> 3 & 3 == 2
        case .wheels: wheels = [0, 2, 4, 6].map { Double(word($0)) / 100 - 100 }
        case .coolant: coolant = Double(d[0] - 40)
        case .intake: intake = Double(d[4] - 40)
        case .fuel: fuel = WebMath.clamp(Double(40895 - word(0)) * 100 / 34944, 0, 100)
        }
    }
}
