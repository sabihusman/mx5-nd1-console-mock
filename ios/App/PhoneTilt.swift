import CoreMotion
import UIKit

/// Streams the way the phone is held.
final class PhoneTilt {
    private let manager = CMMotionManager()
    private var frame: CMAttitudeReferenceFrame?

    /// Hands over the screen's axes in the world, or nil when the phone has no compass heading, and how hard the car is accelerating.
    /// True north needs location access; without it the compass falls back to magnetic north.
    func start(trueNorth: Bool, side: @escaping () -> UIInterfaceOrientation, _ handler: @escaping (ScreenAxes?, CarPush?) -> Void) {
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
            #if DEBUG
            let g = motion.gravity
            if ProcessInfo.processInfo.environment["MX5_LOG_MOTION"] != nil, Int(motion.timestamp * 30) % 30 == 0 {
                let m = motion.attitude.rotationMatrix, s = side(), a = ScreenAxes(m, side: s)
                print("MOTION frame=\(wanted.rawValue) side=\(s.rawValue) gravity=\(g.x),\(g.y),\(g.z) down=\(-m.m13),\(-m.m23),\(-m.m33) heading=\(motion.heading) axes=\(a.json)")
            }
            #endif
            let turned = side(), a = motion.userAcceleration, down = motion.gravity
            handler(wanted == .xArbitraryZVertical ? nil : ScreenAxes(motion.attitude.rotationMatrix, side: turned),
                    CarPush(felt: ScreenAxes.onScreen(a.x, a.y, a.z, side: turned), gravity: ScreenAxes.onScreen(down.x, down.y, down.z, side: turned)))
        }
    }

    func stop() {
        manager.stopDeviceMotionUpdates()
        frame = nil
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

    /// Turns a direction in the phone's own axes into the screen's: right, up, out of the glass.
    static func onScreen(_ x: Double, _ y: Double, _ z: Double, side: UIInterfaceOrientation) -> [Double] {
        switch side {
        case .landscapeLeft: [y, -x, z]
        case .portrait: [x, y, z]
        default: [-y, x, z] // landscapeRight
        }
    }

    var json: String {
        func list(_ v: [Double]) -> String { "[" + v.map { String(format: "%.5f", locale: Locale(identifier: "en_US_POSIX"), $0) }.joined(separator: ",") + "]" }
        return "{right:\(list(right)),up:\(list(up)),out:\(list(out))}"
    }
}
