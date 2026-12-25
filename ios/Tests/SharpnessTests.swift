import SwiftUI
import XCTest
@testable import MX5Console

/// Everything on the screen is drawn with at least one dot for each of the screen's pixels.
@MainActor
final class SharpnessTests: XCTestCase {
    func testEverythingMatchesTheScreensPixels() async throws {
        let window = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first), pixels = window.screen.scale
        for theme in [Theme.dark, .light] {
            for page in ConsoleWindow.allCases {
                for isLarge in [false, true] {
                    let model = DashboardModel(mode: .perf)
                    model.theme = theme
                    model.window = page
                    for _ in 0..<120 { model.tick(1.0 / 60) }
                    if isLarge { model.stage.open(DialSpot.all(in: page)[0]); for _ in 0..<120 { model.tick(1.0 / 60) } }
                    let host = UIHostingController(rootView: ConsoleScreen(model: model, runs: false).ignoresSafeArea())
                    host.view.frame = CGRect(origin: .zero, size: LookComparison.size)
                    host.safeAreaRegions = []
                    window.addSubview(host.view)
                    defer { host.view.removeFromSuperview() }
                    try await Task.sleep(for: .milliseconds(300))
                    var count = 0
                    func check(_ layer: CALayer, scaledBy outer: Double) {
                        let t = layer.affineTransform(), scale = outer * hypot(t.a, t.b)
                        // Shapes and plain colours have no dots of their own.
                        if layer.contents != nil || String(describing: type(of: layer)).contains("RB"), !layer.bounds.isEmpty, !layer.isHidden {
                            var dots = layer.contentsScale
                            if let contents = layer.contents, CFGetTypeID(contents as CFTypeRef) == CGImage.typeID { dots = Double((contents as! CGImage).width) / layer.bounds.width }
                            count += 1
                            if dots / scale < pixels * 0.99 { XCTFail("\(page) \(theme)\(isLarge ? " enlarged" : ""): \(type(of: layer)) \(layer.bounds.size) has \(dots / scale) dots to a point, the screen \(pixels)") }
                        }
                        layer.sublayers?.forEach { check($0, scaledBy: scale) }
                    }
                    check(host.view.layer, scaledBy: 1)
                    print("SHARP \(page) \(theme) \(isLarge): \(count) layers")
                    XCTAssertGreaterThan(count, 10, "the layers were not found")
                }
            }
        }
    }
}
