import Foundation

/// Every reading as the dashboard words it. Missing values are a dash, never a zero.
struct ReadingText {
    let drive: DriveSnapshot
    let unit: SpeedUnit

    static let missing = "—"
    private func number(_ value: Double?, _ places: Int = 0, _ suffix: String = "") -> String {
        value.map { WebMath.fixed($0, places) + suffix } ?? Self.missing
    }
    private func whole(_ value: Double?) -> String { value.map(WebMath.whole) ?? Self.missing }
    /// From miles an hour, or miles.
    private func inUnit(_ value: Double?) -> Double? { value.map { $0 * unit.perMile } }

    // Driving
    var speed: String { whole(inUnit(drive.speed)) }
    var rpm: String { roundedRPM.map(String.init) ?? Self.missing }
    var fuelLabel: String { fuel + (drive.fuel == nil ? " · FUEL" : "% · FUEL") }
    var g: String { number(drive.g, 2, " G") }
    var peakG: String { number(drive.peakG, 2) }
    private var roundedRPM: Int? { drive.rpm.map { Int(WebMath.round($0 / 10) * 10) } }

    // Engine
    var coolant: String { whole(drive.coolant) }
    var coolantStatus: String { drive.coolant.map { $0 > 108 ? "HIGH TEMP" : "NORMAL" } ?? "NO DATA" }
    var ignition: String { "IGNITION " + (drive.illustration.map { WebMath.whole($0.ignition) + "°" } ?? Self.missing) }
    var load: String { whole(drive.load) }
    var airflow: String { "MAF " + number(drive.illustration?.airflow, 1, " g/s") }
    var intake: String { whole(drive.intake) }
    var airFuel: String { "AIR / FUEL " + number(drive.illustration?.airFuel, 1) }

    // Session
    var fuel: String { whole(drive.fuel) }
    var range: String { inUnit(drive.illustration?.range).map { "~" + WebMath.whole($0) + " " + unit.distance } ?? Self.missing }
    var distance: String { WebMath.fixed(drive.distance * unit.perMile, 1) }
    /// The small trip dial drops the decimal once there is no room for it.
    var shortDistance: String { let miles = drive.distance * unit.perMile; return miles >= 99.95 ? WebMath.whole(miles) : distance }
    var averageSpeed: String { whole(inUnit(drive.averageSpeed)) }
    var maxSpeed: String { number(inUnit(drive.maxSpeed)) }
    var mpg: String { number(drive.mpg, 1) }
    var duration: String { Self.clock(drive.elapsed, hours: true) }
    var volts: String { number(drive.volts, 1) }
    var batteryStatus: String { drive.volts.map { $0 < 12.2 ? "LOW VOLTAGE" : "CHARGING" } ?? "NO DATA" }

    // Dynamics
    var brake: String { number(drive.chassis.brakeBar) }
    var steering: String { number(drive.chassis.steering, 0, "°") }
    var yaw: String { number(drive.chassis.yaw, 1, " °/s") }
    var wheels: [String] { drive.chassis.wheels.map { number(inUnit($0), 1) } }
    var oxygen: String { number(drive.chassis.o2Volts, 2, " V") }
    var manifold: String { number(drive.chassis.mapKpa, 0, " kPa") }
    var barometer: String { number(drive.chassis.baroKpa, 0, " kPa") }
    var lambda: String { number(drive.chassis.lambda, 2) }
    var oil: String { number(drive.chassis.oilEstimateC, 0, " °C") }

    // Drive School. The mode score counts parts the app cannot measure yet, so with the car the dial shows rev matching instead.
    var modeTitle: String { drive.modeEvents < 3 ? "CALIBRATING" : drive.mode.title }
    var revMatch: String { drive.revMatchScore.map(String.init) ?? Self.missing }
    var shiftCount: String { String(drive.shiftCount) }
    var score: Int? { drive.source == .car ? drive.revMatchScore : drive.modeScore }
    var modeScore: String { score.map(String.init) ?? Self.missing }
    var scoreTitle: String { drive.source == .car ? "REV MATCH" : "MODE SCORE" }
    var sideScore: (title: String, value: String) {
        drive.source == .car ? ("LAST", drive.downshifts.first.map { String($0.score) } ?? Self.missing) : ("REV MATCH", revMatch)
    }

    // Power dial: simulated, never a measurement
    var horsepower: String { whole(drive.illustration?.power?.hp) }
    var torque: String { whole(drive.illustration?.power?.torque) }

    // Footer strips
    var stripSpeed: String { speed + " " + unit.rawValue }
    var stripRPM: String { roundedRPM.map { $0 < 1000 ? String($0) : "\($0 / 1000)," + String(format: "%03d", $0 % 1000) } ?? Self.missing }
    var stripCoolant: String { coolant + " °C" }
    var stripIntake: String { intake + " °C" }
    var stripThrottle: String { whole(drive.throttle) + " %" }
    var stripPeak: String { peakG + " G" }
    var stripMPG: String { mpg + " MPG" }

    static func clock(_ seconds: Double, hours: Bool = false) -> String {
        let s = Int(seconds)
        return (hours ? String(format: "%02d:", s / 3600) : "") + String(format: "%02d:%02d", s / 60 % 60, s % 60)
    }
}
