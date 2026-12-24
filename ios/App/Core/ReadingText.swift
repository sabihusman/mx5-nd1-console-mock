import Foundation

/// Every reading as the dashboard words it. Missing values are a dash, never a zero.
struct ReadingText {
    let drive: DriveSimulation
    let unit: SpeedUnit

    private var r: Readings { drive.readings }
    private var chassis: Dynamics { Dynamics(r, clock: drive.time, unit: unit) }
    private func optional(_ value: Double?, _ places: Int = 0, _ suffix: String = "") -> String {
        value.map { WebMath.fixed($0, places) + suffix } ?? "—"
    }

    // Driving
    var speed: String { WebMath.whole(r.speed * unit.perMile) }
    var rpm: String { String(roundedRPM) }
    var gearCaption: String { r.clutch ? "SHIFTING" : drive.gearLabel == "—" ? "CALCULATING" : "GEAR" }
    var fuelLabel: String { fuel + "% · FUEL" }
    var g: String { WebMath.fixed(r.g, 2) + " G" }
    var peakG: String { WebMath.fixed(drive.peakG, 2) }
    private var roundedRPM: Int { Int(WebMath.round(r.rpm / 10) * 10) }

    // Engine
    var coolant: String { WebMath.whole(r.coolant) }
    var coolantStatus: String { r.coolant > 108 ? "HIGH TEMP" : "NORMAL" }
    var ignition: String { "IGNITION " + WebMath.whole(10 + r.throttle * 0.08) + "°" }
    var load: String { WebMath.whole(r.load) }
    var airflow: String { "MAF " + WebMath.fixed(r.rpm * r.load / 7800, 1) + " g/s" }
    var intake: String { WebMath.whole(r.intake) }
    var airFuel: String { "AIR / FUEL " + (r.throttle > 75 ? "12.8" : "14.7") }

    // Session
    var fuel: String { WebMath.whole(r.fuel) }
    var range: String { "~" + WebMath.whole(r.fuel * 3.09 * unit.perMile) + " " + unit.distance }
    var distance: String { WebMath.fixed(drive.distance * unit.perMile, 1) }
    /// The small trip dial drops the decimal once there is no room for it.
    var shortDistance: String { let miles = drive.distance * unit.perMile; return miles >= 99.95 ? WebMath.whole(miles) : distance }
    var averageSpeed: String { WebMath.whole(DriveSimulation.averageSpeed * unit.perMile) }
    var maxSpeed: String { WebMath.fixed(drive.maxSpeed * unit.perMile, 0) }
    var mpg: String { WebMath.fixed(r.mpg, 1) }
    var duration: String { Self.clock(1722 + drive.elapsed, hours: true) }
    var volts: String { WebMath.fixed(r.volts, 1) }
    var batteryStatus: String { r.volts < 12.2 ? "LOW VOLTAGE" : "CHARGING" }

    // Dynamics
    var brake: String { optional(chassis.brakeBar) }
    var steering: String { optional(chassis.steering, 0, "°") }
    var yaw: String { optional(chassis.yaw, 1, " °/s") }
    var wheels: [String] { chassis.wheels.map { optional($0, 1) } }
    var oxygen: String { optional(chassis.o2Volts, 2, " V") }
    var manifold: String { optional(chassis.mapKpa, 0, " kPa") }
    var barometer: String { optional(chassis.baroKpa, 0, " kPa") }
    var lambda: String { optional(chassis.lambda, 2) }
    var oil: String { optional(chassis.oilEstimateC, 0, " °C") }

    // Drive School
    var modeScore: String { String(drive.modeScore) }
    var modeTitle: String { drive.modeEvents < 3 ? "CALIBRATING" : drive.mode.title }
    var revMatch: String { drive.revMatchScore.map(String.init) ?? "—" }
    var shiftCount: String { String(8 + drive.blips) }

    // Power dial: simulated, never a measurement
    var horsepower: String { DemoPower(rpm: r.rpm, throttle: r.throttle).map { WebMath.whole($0.hp) } ?? "—" }
    var torque: String { DemoPower(rpm: r.rpm, throttle: r.throttle).map { WebMath.whole($0.torque) } ?? "—" }

    // Footer strips
    var stripSpeed: String { speed + " " + unit.rawValue }
    var stripRPM: String { let n = roundedRPM; return n < 1000 ? String(n) : "\(n / 1000)," + String(format: "%03d", n % 1000) }
    var stripCoolant: String { coolant + " °C" }
    var stripIntake: String { intake + " °C" }
    var stripThrottle: String { WebMath.whole(r.throttle) + " %" }
    var stripPeak: String { peakG + " G" }
    var stripMPG: String { mpg + " MPG" }

    static func clock(_ seconds: Double, hours: Bool = false) -> String {
        let s = Int(seconds)
        return (hours ? String(format: "%02d:", s / 3600) : "") + String(format: "%02d:%02d", s / 60 % 60, s % 60)
    }
}
