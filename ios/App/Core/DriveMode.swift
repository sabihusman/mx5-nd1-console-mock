import Foundation

/// The Drive School target. Raw values match the web app's saved setting.
enum DriveMode: String, CaseIterable, Codable {
    case eco, city, perf

    var title: String {
        switch self {
        case .eco: "ECO"
        case .city: "CITY"
        case .perf: "PERFORMANCE"
        }
    }

    /// The upshift window in RPM. Estimates that still need checking on the car.
    var shiftWindow: ClosedRange<Double> {
        switch self {
        case .eco: 2000...2500
        case .city: 2450...2950
        case .perf: 6300...6800
        }
    }

    var tip: String {
        switch self {
        case .eco: "Earlier shifts and a steady throttle. Let the car coast in gear when appropriate."
        case .city: "Smooth inputs, clean clutch engagement. A little space makes every input calmer."
        case .perf: "Match the revs, then release the clutch smoothly. Precision, never pace."
        }
    }

    var changeNotice: String {
        switch self {
        case .eco: "Eco · earlier shifts, more coasting."
        case .city: "City · smoothness and clean engagements."
        case .perf: "Performance · precision, never pace."
        }
    }

    /// Tapping the knob goes round; swiping it stops at either end.
    var next: DriveMode { Self.allCases[(Self.allCases.firstIndex(of: self)! + 1) % 3] }
    func moved(by direction: Int) -> DriveMode {
        Self.allCases[min(2, max(0, Self.allCases.firstIndex(of: self)! + direction.signum()))]
    }
}

enum SpeedUnit: String, CaseIterable, Codable {
    case mph
    case kmh = "km/h"

    var perMile: Double { self == .mph ? 1 : 1.609344 }
    var distance: String { self == .mph ? "mi" : "km" }
    var distanceTitle: String { self == .mph ? "MILES" : "KILOMETRES" }
}
