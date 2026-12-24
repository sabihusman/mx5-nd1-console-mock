import Foundation

/// Any dial on screen: one of Driving's five slots, or a fixed dial in another window.
enum DialID: Hashable {
    case slot(GaugeSlot), gauge(GaugeKind), tripComputer, score
}

/// Where each window's dials sit, in design pixels.
struct DialSpot {
    let id: DialID
    /// Left and top edges, and the diameter before the design's enlargement.
    let x, y, d: Double
    var rim = 5.0

    /// The web design enlarges each window's contents by this much, rims and shadows included.
    static let enlarged = 1.035

    var width: Double { d * Self.enlarged }
    var centre: CGPoint { CGPoint(x: x + width / 2, y: y + width / 2) }

    static func all(in window: ConsoleWindow) -> [DialSpot] {
        switch window {
        case .drive: [.init(id: .slot(.left), x: 49.91, y: 103.12, d: 210.72), .init(id: .slot(.center), x: 290.78, y: 28.78, d: 282.55), .init(id: .slot(.right), x: 606, y: 103.12, d: 210.72),
                      .init(id: .slot(.miniLeft), x: 209.39, y: 16.59, d: 86.07, rim: 4), .init(id: .slot(.miniRight), x: 575.53, y: 16.59, d: 86.07, rim: 4)]
        case .engine: three(.gauge(.load), .gauge(.coolant), .gauge(.intake))
        case .session: three(.gauge(.fuel), .tripComputer, .gauge(.battery))
        case .dynamics: [.init(id: .gauge(.brake), x: 45.77, y: 80.27, d: 248), .init(id: .gauge(.steer), x: 308.66, y: 23.35, d: 248), .init(id: .gauge(.wheels), x: 571.55, y: 80.27, d: 248)]
        case .school: [.init(id: .score, x: 60.26, y: 16.77, d: 305.76)]
        }
    }

    private static func three(_ a: DialID, _ b: DialID, _ c: DialID) -> [DialSpot] {
        [.init(id: a, x: 49.91, y: 103.12, d: 210.72), .init(id: b, x: 290.78, y: 28.78, d: 282.55), .init(id: c, x: 606, y: 103.12, d: 210.72)]
    }

    static func slot(_ slot: GaugeSlot) -> DialSpot { all(in: .drive).first { $0.id == .slot(slot) }! }

    static func hit(_ point: CGPoint, in window: ConsoleWindow) -> DialSpot? {
        func reach(_ spot: DialSpot) -> Double { hypot(point.x - spot.centre.x, point.y - spot.centre.y) / (spot.width / 2) }
        return all(in: window).min { reach($0) < reach($1) }.flatMap { reach($0) <= 1.04 ? $0 : nil }
    }
}
