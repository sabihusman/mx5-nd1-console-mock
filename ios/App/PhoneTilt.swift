import CoreMotion
import UIKit

/// Streams the phone's measured orientation to the dashboard.
final class PhoneTilt {
    struct Reading {
        /// W3C orientation angles, used by the page when sun-driven reflections are off.
        let beta, gamma: Double
        /// The screen's axes in the world, or nil when the phone has no compass heading.
        let axes: ScreenAxes?
    }

    private let manager = CMMotionManager()
    private var frame: CMAttitudeReferenceFrame?

    /// True north needs location access; without it the compass falls back to magnetic north.
    func start(trueNorth: Bool, side: @escaping () -> UIInterfaceOrientation, _ handler: @escaping (Reading) -> Void) {
        guard manager.isDeviceMotionAvailable else { return }
        let available = CMMotionManager.availableAttitudeReferenceFrames()
        let wanted: CMAttitudeReferenceFrame
        if trueNorth, available.contains(.xTrueNorthZVertical) { wanted = .xTrueNorthZVertical }
        else if available.contains(.xMagneticNorthZVertical) { wanted = .xMagneticNorthZVertical }
        else { wanted = .xArbitraryZVertical }
        if manager.isDeviceMotionActive, frame == wanted { return }
        manager.stopDeviceMotionUpdates()
        frame = wanted
        manager.deviceMotionUpdateInterval = 1 / 30
        manager.showsDeviceMovementDisplay = true
        manager.startDeviceMotionUpdates(using: wanted, to: .main) { motion, _ in
            guard let motion else { return }
            let g = motion.gravity
            #if DEBUG
            if ProcessInfo.processInfo.environment["MX5_LOG_MOTION"] != nil, Int(motion.timestamp * 30) % 30 == 0 {
                let m = motion.attitude.rotationMatrix, s = side(), a = ScreenAxes(m, side: s)
                print("MOTION frame=\(wanted.rawValue) side=\(s.rawValue) gravity=\(g.x),\(g.y),\(g.z) down=\(-m.m13),\(-m.m23),\(-m.m33) heading=\(motion.heading) axes=\(a.json)")
            }
            #endif
            let angles = Self.angles(x: g.x, y: g.y, z: g.z)
            let hasNorth = wanted != .xArbitraryZVertical
            handler(Reading(beta: angles.beta, gamma: angles.gamma,
                            axes: hasNorth ? ScreenAxes(motion.attitude.rotationMatrix, side: side()) : nil))
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        frame = nil
    }

    /// Gravity in the device frame (face up is z = -1) to degrees.
    static func angles(x: Double, y: Double, z: Double) -> (beta: Double, gamma: Double) {
        let beta = asin(min(1, max(-1, -y)))
        let gamma = atan2(x, -z)
        return (beta * 180 / .pi, gamma * 180 / .pi)
    }
}

/// Unit vectors [east, north, up] for the screen's right edge, top edge and outward normal.
struct ScreenAxes: Equatable {
    let right, up, out: [Double]

    init(right: [Double], up: [Double], out: [Double]) { (self.right, self.up, self.out) = (right, up, out) }

    /// Core Motion's matrix takes world vectors (x north, y west, z up) to device vectors,
    /// so its rows are the device's own axes expressed in the world.
    init(_ m: CMRotationMatrix, side: UIInterfaceOrientation) {
        func world(_ x: Double, _ y: Double, _ z: Double) -> [Double] { [-y, x, z] }
        let deviceX = world(m.m11, m.m12, m.m13), deviceY = world(m.m21, m.m22, m.m23)
        func negated(_ v: [Double]) -> [Double] { v.map { -$0 } }
        out = world(m.m31, m.m32, m.m33)
        switch side {
        case .landscapeLeft: (right, up) = (deviceY, negated(deviceX))
        case .portrait: (right, up) = (deviceX, deviceY)
        default: (right, up) = (negated(deviceY), deviceX) // landscapeRight: top of the phone on the left
        }
    }

    var json: String {
        func list(_ v: [Double]) -> String { "[" + v.map { String(format: "%.5f", locale: Locale(identifier: "en_US_POSIX"), $0) }.joined(separator: ",") + "]" }
        return "{right:\(list(right)),up:\(list(up)),out:\(list(out))}"
    }
}
