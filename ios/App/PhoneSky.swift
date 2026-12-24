import CoreLocation
import UIKit

/// Gathers the time, the phone's place and the way it is held, for the reflections, and the car's acceleration for the G dial.
/// Nothing leaves the phone.
@MainActor
final class PhoneSky {
    private let tilt = PhoneTilt()
    private let location = OneShotLocation()
    private var coordinate: CLLocationCoordinate2D?
    private var axes: ScreenAxes?
    /// Nil without motion sensors, as in the simulator.
    private(set) var push: CarPush?
    private var isOn = false
    /// Design review only: a fixed moment instead of now.
    var fixedDate: Date?

    var sky: SunLight.Sky {
        var sky = SunLight.Sky(date: fixedDate ?? Date(), axes: axes)
        if let coordinate { (sky.latitude, sky.longitude, sky.isPlaceKnown) = (coordinate.latitude, coordinate.longitude, true) }
        return sky
    }

    /// Asks for permission on first launch, then refreshes the place each time the app is opened.
    func start() {
        isOn = true
        startTilt()
        location.request { [weak self] result in
            guard let self, case .success(let coordinate) = result else { return }
            self.coordinate = coordinate
            if isOn { startTilt() } // now with true north
        }
    }

    func stop() {
        isOn = false
        tilt.stop()
        push = nil
    }

    private func startTilt() {
        tilt.start(trueNorth: coordinate != nil, side: {
            UIApplication.shared.connectedScenes.lazy.compactMap { $0 as? UIWindowScene }.first?.effectiveGeometry.interfaceOrientation ?? .landscapeRight
        }) { [weak self] axes, push in
            self?.axes = axes
            self?.push = push
        }
    }
}
