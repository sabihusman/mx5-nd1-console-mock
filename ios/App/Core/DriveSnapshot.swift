import Foundation

/// Where the readings come from. Raw values are saved.
enum DriveSource: String { case demo, car }

/// Everything the gauges show at one moment, from the simulated drive or from the car. Nil means not known, and shows as a dash.
struct DriveSnapshot: Equatable {
    var source = DriveSource.demo
    var mode: DriveMode
    /// Speeds are in mph and distances in miles, whatever the driver has chosen to see.
    var speed, rpm, throttle, coolant, intake, fuel: Double?
    var load, volts, mpg: Double?
    var clutch: Bool?
    var gear = "—", gearCaption = "GEAR"
    /// g, positive to the right and forwards.
    var gx, gy, peakG: Double?
    var peakAt: CGPoint?
    var chassis = Dynamics()

    var distance = 0.0, elapsed = 0.0
    var averageSpeed, maxSpeed: Double?

    var shiftCue = ShiftCue.contextOnly
    /// The revs a downshift should aim for.
    var blipTarget: Int?
    var downshifts: [Downshift] = []
    var shiftCount = 0
    /// Shifts graded since the mode was last changed.
    var modeEvents = 0
    var modeScore: Int?
    var illustration: Illustration?

    var g: Double? { if let gx, let gy { hypot(gx, gy) } else { nil } }
    var revMatchScore: Int? { Downshift.average(downshifts) }
    var warning: DriveWarning? { DriveWarning(coolant: coolant, volts: volts) }
    var lamps: [ShiftCue.Lamp] { shiftCue.lamps(rpm: rpm ?? 0, mode: mode) }

    /// Figures the web design makes up from the simulated revs and throttle. The car never has them.
    struct Illustration: Equatable {
        let ignition, airflow, airFuel, range: Double
        let power: DemoPower?
    }
}
