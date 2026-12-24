import Foundation

/// JavaScript's number rules, so the app shows the same digits as the web dashboard.
enum WebMath {
    /// `Math.round`: halves go up, including for negative numbers.
    static func round(_ value: Double) -> Double { (value + 0.5).rounded(.down) }

    static func whole(_ value: Double) -> String { String(Int(round(value))) }

    /// `toFixed`: exact halves go away from zero, where `String(format:)` would go to even.
    static func fixed(_ value: Double, _ places: Int) -> String {
        if value == 0 { return String(format: "%.\(places)f", 0.0) }
        let scaled = value * pow(10, Double(places))
        if abs(scaled).truncatingRemainder(dividingBy: 1) == 0.5, scaled / pow(10, Double(places)) == value {
            return String(format: "%.\(places)f", scaled.rounded(.toNearestOrAwayFromZero) / pow(10, Double(places)))
        }
        return String(format: "%.\(places)f", value)
    }

    static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double { min(high, max(low, value)) }
}
