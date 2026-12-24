import SwiftUI
import WebKit
import XCTest
@testable import MX5Console

/// Stops the web page and the native window at the same instant, under the same light, and compares the pictures.
/// To keep the pictures, set TEST_RUNNER_MX5_LOOKS to a folder when running xcodebuild.
@MainActor
final class LookTests: XCTestCase {
    private static let size = CGSize(width: 874, height: 402)
    /// Where the native window has something to compare, in design pixels.
    private static let dials = ["speed": CGRect(x: 49, y: 103, width: 220, height: 220), "rpm": CGRect(x: 290, y: 4, width: 294, height: 318), "g": CGRect(x: 605, y: 103, width: 220, height: 220)]

    /// A page clock that only moves when told, stopped at early afternoon on a fixed day.
    private static let clock = """
    (() => {
      let now = 1000, next = null;
      const RealDate = Date, noon = RealDate.UTC(2026, 5, 21, 20, 0, 0);
      window.Date = class extends RealDate { constructor(...a) { a.length ? super(...a) : super(noon); } static now() { return noon; } };
      performance.now = () => now;
      window.requestAnimationFrame = f => { next = f; return 1; };
      // Colours change at once here, so there is no fade to wait for.
      addEventListener('DOMContentLoaded', () => { const s = document.createElement('style'); s.textContent = '*,*::before,*::after{transition:none!important}'; document.head.append(s); });
      window.runFrames = n => { for (let i = 0; i < n; i++) { const f = next; next = null; f(now); now += 16; } };
    })();
    """

    func testStandingStill() async throws { try await compare(frames: 1100, name: "still") }
    func testShiftWindow() async throws { try await compare(frames: 172, name: "shift", mustCue: true) }
    func testClutchIn() async throws { try await compare(frames: 190, name: "clutch") }
    func testCruise() async throws { try await compare(frames: 2500, name: "cruise") }

    private func compare(frames: Int, name: String, mustCue: Bool = false) async throws {
        let window = try window()
        let bounds = CGRect(origin: .zero, size: Self.size)

        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.userContentController.addUserScript(WKUserScript(source: Self.clock, injectionTime: .atDocumentStart, forMainFrameOnly: true))
        let web = WKWebView(frame: bounds, configuration: configuration)
        web.scrollView.contentInsetAdjustmentBehavior = .never
        window.addSubview(web)
        defer { web.removeFromSuperview() }
        web.loadHTMLString(try ConsolePage.html(), baseURL: ConsolePage.origin)
        for _ in 0..<100 {
            if (try? await web.evaluateJavaScript("typeof runFrames === 'function' && document.readyState === 'complete'")) as? Bool == true { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        _ = try await web.evaluateJavaScript("runFrames(\(frames + 1)); true")
        let vars = try await web.evaluateJavaScript("(() => { const s = getComputedStyle(document.documentElement); return ['--light-angle','--light-x','--light-y','--light-opacity','--gloss-turn'].map(k => parseFloat(s.getPropertyValue(k))); })()")
        let light = try XCTUnwrap(vars as? [Double])
        let color = try await web.evaluateJavaScript("getComputedStyle(document.documentElement).getPropertyValue('--light-color').split(',').map(Number)") as! [Double]
        let webPicture = try await web.takeSnapshot(configuration: nil)

        let model = DashboardModel()
        model.light = GlassLight(angle: light[0], x: light[1] / 100, y: light[2] / 100, opacity: light[3], color: Color(.sRGB, red: color[0] / 255, green: color[1] / 255, blue: color[2] / 255), glossTurn: light[4])
        model.tick(0)
        for _ in 0..<frames { model.tick(0.016) }
        if mustCue { XCTAssertEqual(model.shown.shiftCue, .shift) }
        let webTexts = try await web.evaluateJavaScript("['speed-number','tach-number','tach-gear','g-number'].map(id => document.querySelector(`[id$=\"--${id}\"]`).textContent)") as? [String]
        XCTAssertEqual([model.text.speed, model.text.rpm, model.shown.gearLabel, model.text.g], webTexts)

        let nativePicture = try await picture(of: model, size: Self.size)
        try save(webPicture, "\(name)-web")
        try save(nativePicture, "\(name)-native")
        for (dial, area) in Self.dials {
            let difference = try Self.difference(webPicture, nativePicture, in: area)
            print("LOOK \(name) \(dial) \(String(format: "%.2f", difference))")
            XCTAssertLessThan(difference, 2.5, "\(name): the \(dial) dial no longer looks like the web design")
        }
    }

    /// A bigger or smaller iPhone shows the same window, only scaled.
    func testOtherPhoneSizes() async throws {
        let model = DashboardModel()
        for _ in 0..<172 { model.tick(0.016) }
        let reference = try await picture(of: model, size: Self.size)
        for size in [CGSize(width: 956, height: 440), CGSize(width: 844, height: 390)] {
            let whole = try await picture(of: model, size: size)
            try save(whole, "size-\(Int(size.width))")
            // Phones differ slightly in shape, so compare only the part that holds the design.
            let canvas = ConsolePage.frame(in: CGRect(origin: .zero, size: size))
            let other = UIGraphicsImageRenderer(size: canvas.size).image { _ in whole.draw(at: CGPoint(x: -canvas.minX, y: -canvas.minY)) }
            for (dial, area) in Self.dials { let d = try Self.difference(reference, other, in: area); print("LOOK \(Int(size.width)) \(dial) \(String(format: "%.2f", d))"); XCTAssertLessThan(d, 1.5, "\(size) \(dial)") }
        }
        // The one supported shape that is taller than the design.
        try save(try await picture(of: model, size: CGSize(width: 667, height: 375)), "size-se")
    }

    private func window() throws -> UIWindow {
        try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first)
    }

    private func picture(of model: DashboardModel, size: CGSize) async throws -> UIImage {
        let bounds = CGRect(origin: .zero, size: size)
        let host = UIHostingController(rootView: DrivingWindow(model: model, runs: false).ignoresSafeArea())
        host.view.frame = bounds
        host.safeAreaRegions = []
        try window().addSubview(host.view)
        defer { host.view.removeFromSuperview() }
        try await Task.sleep(for: .milliseconds(300))
        return UIGraphicsImageRenderer(bounds: bounds).image { _ in host.view.drawHierarchy(in: bounds, afterScreenUpdates: true) }
    }

    private func save(_ picture: UIImage, _ name: String) throws {
        guard let folder = ProcessInfo.processInfo.environment["MX5_LOOKS"] else { return }
        try picture.pngData()?.write(to: URL(fileURLWithPath: folder).appendingPathComponent("\(name).png"))
    }

    /// Average difference per colour channel, 0 to 255. One sample covers three design pixels,
    /// so hairline differences in how edges are smoothed do not hide real ones.
    private static func difference(_ a: UIImage, _ b: UIImage, in area: CGRect) throws -> Double {
        let grain = 3.0, width = Int(area.width / grain), height = Int(area.height / grain)
        func pixels(_ image: UIImage) throws -> [UInt8] {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let small = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
                context.cgContext.interpolationQuality = .high
                image.draw(in: CGRect(x: -area.minX / grain, y: -area.minY / grain, width: size.width / grain, height: size.height / grain))
            }
            var data = [UInt8](repeating: 0, count: width * height * 4)
            let context = try XCTUnwrap(CGContext(data: &data, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
            context.draw(small.cgImage!, in: CGRect(x: 0, y: 0, width: width, height: height))
            return data
        }
        let x = try pixels(a), y = try pixels(b)
        return Double(zip(x, y).reduce(0) { $0 + abs(Int($1.0) - Int($1.1)) }) / Double(width * height * 3)
    }
}
