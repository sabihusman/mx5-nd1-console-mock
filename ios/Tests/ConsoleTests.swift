import CoreMotion
import XCTest
@testable import MX5Console

final class ConsoleTests: XCTestCase {
    func testBundledDashboardStillAcceptsTheAppViewport() throws {
        let html = try ConsolePage.html()
        XCTAssertTrue(html.contains(ConsolePage.appViewport))
        XCTAssertFalse(html.contains(ConsolePage.webViewport))
        // Page features the bridge relies on.
        for needle in ["'deviceorientation'", "navigator.geolocation.getCurrentPosition", "class=\"window-dots\"", "id=\"download\""] {
            XCTAssertTrue(html.contains(needle), needle)
        }
    }

    func testCanvasKeepsItsShapeOnEveryPhone() {
        for size in [CGSize(width: 844, height: 390), CGSize(width: 874, height: 402), CGSize(width: 956, height: 440), CGSize(width: 667, height: 375)] {
            let frame = ConsolePage.frame(in: CGRect(origin: .zero, size: size))
            XCTAssertEqual(frame.width / frame.height, 874.0 / 402, accuracy: 0.001)
            XCTAssertLessThanOrEqual(frame.width, size.width + 0.001)
            XCTAssertLessThanOrEqual(frame.height, size.height + 0.001)
        }
    }

    /// The page turns beta and gamma back into gravity; the round trip must match the sensor.
    func testTiltAnglesReproduceGravity() {
        for (x, y, z) in [(0.0, 0.0, -1.0), (0.0, -1.0, 0.0), (-0.96, 0.0, -0.28), (0.96, 0.0, -0.28), (0.48, -0.6, -0.64)] {
            let a = PhoneTilt.angles(x: x, y: y, z: z)
            let b = a.beta * .pi / 180, g = a.gamma * .pi / 180
            XCTAssertEqual(sin(g) * cos(b), x, accuracy: 1e-9)
            XCTAssertEqual(-sin(b), y, accuracy: 1e-9)
            XCTAssertEqual(cos(g) * cos(b), -z, accuracy: 1e-9)
        }
    }

    /// Phone upright in landscape with the camera on the left, screen facing south, viewer looking north.
    /// Device x then points up, device y west and device z south.
    func testScreenAxesForAnUprightPhoneFacingSouth() {
        // Rows are device axes in Core Motion's world: x north, y west, z up.
        let m = CMRotationMatrix(m11: 0, m12: 0, m13: 1, m21: 0, m22: 1, m23: 0, m31: -1, m32: 0, m33: 0)
        let axes = ScreenAxes(m, side: .landscapeRight)
        XCTAssertEqual(axes.right.map { $0 + 0 }, [1, 0, 0])
        XCTAssertEqual(axes.up.map { $0 + 0 }, [0, 0, 1])
        XCTAssertEqual(axes.out.map { $0 + 0 }, [0, -1, 0])
        // Turned end over end, the same view has device x and y reversed.
        let flipped = CMRotationMatrix(m11: 0, m12: 0, m13: -1, m21: 0, m22: -1, m23: 0, m31: -1, m32: 0, m33: 0)
        XCTAssertEqual(ScreenAxes(flipped, side: .landscapeLeft), axes)
    }

    func testDashboardReadsTheRealSunInputs() throws {
        let html = try ConsolePage.html()
        for needle in ["window.mx5Sun", "real?.axes", "real?.location"] { XCTAssertTrue(html.contains(needle), needle) }
    }
}
