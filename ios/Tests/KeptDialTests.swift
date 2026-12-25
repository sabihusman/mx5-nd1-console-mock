import SwiftUI
import XCTest
@testable import MX5Console

/// Dials are drawn again only when what they show has changed. A dial that has been on show through every change must
/// look exactly like one made just now; otherwise it is showing something old.
@MainActor
final class KeptDialTests: XCTestCase {
    private static let faces = GaugeKind.allCases.flatMap { ["\($0)", "small \($0)"] } + ["trip computer", "score"]
    private static let across = 6, side = 120.0
    private static func place(_ i: Int) -> CGRect { CGRect(x: Double(i % across) * side, y: Double(i / across) * side, width: side, height: side) }
    private static let size = CGSize(width: Double(across) * side, height: Double((faces.count + across - 1) / across) * side)

    private struct Sheet: View {
        let feed: DialFeed
        let model: DashboardModel
        var body: some View {
            ZStack(alignment: .topLeading) {
                Color(dark: 0x111111, light: 0xeeeeee)
                ForEach(faces.indices, id: \.self) { i in
                    face(faces[i]).frame(width: side, height: side).offset(x: place(i).minX, y: place(i).minY)
                }
            }
            .environment(\.colorScheme, model.theme == .light ? .light : .dark)
            .ignoresSafeArea()
        }
        @ViewBuilder private func face(_ name: String) -> some View {
            switch name {
            case "trip computer": TripComputerFace(text: feed.text)
            case "score": ScoreFace(text: feed.text)
            default: GaugeFace(kind: GaugeKind(rawValue: name.replacingOccurrences(of: "small ", with: ""))!, feed: feed, small: name.hasPrefix("small"))
            }
        }
    }

    private func host(_ model: DashboardModel, _ feed: DialFeed) throws -> UIHostingController<Sheet> {
        let window = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first)
        let host = UIHostingController(rootView: Sheet(feed: feed, model: model))
        host.safeAreaRegions = []
        host.view.frame = CGRect(origin: .zero, size: Self.size)
        window.addSubview(host.view)
        return host
    }

    private func picture(_ host: UIHostingController<Sheet>) -> UIImage {
        UIGraphicsImageRenderer(bounds: host.view.bounds).image { _ in host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true) }
    }

    func testDialsNeverShowAnythingOld() async throws {
        let model = DashboardModel(mode: .perf), feed = DialFeed(model)
        func drive(_ seconds: Double) { for _ in 0..<Int(seconds * 60) { model.tick(1.0 / 60) } }
        drive(20)
        feed.move(); feed.read()
        let kept = try host(model, feed)
        defer { kept.view.removeFromSuperview() }
        // Small steps, so that a dial's readings change one at a time and none can be left out unnoticed.
        let changes: [(String, () -> Void)] = (1...16).map { step in ("step \(step)", { drive(0.35) }) } + [
            ("a minute", { drive(60) }), ("coolant warning", { model.show(.coolant); drive(1) }), ("voltage warning", { model.show(.voltage); drive(1) }),
            ("no warning", { model.show(nil); drive(1) }), ("other unit", { model.unit = model.unit == .mph ? .kmh : .mph; drive(0.1) }), ("Light", { model.theme = .light }), ("Dark", { model.theme = .dark }),
            ("no readings", { model.source = .car; drive(0.5) }), ("readings again", { model.source = .demo; drive(5) }),
        ]
        for (name, change) in changes {
            change()
            feed.move(); feed.read()
            let new = try host(model, DialFeed(model))
            defer { new.view.removeFromSuperview() }
            // Colours fade, and a picture can be taken before the last of it is on the screen. An old reading would stay.
            var old: [String] = []
            for _ in 0..<12 {
                try await Task.sleep(for: .milliseconds(250))
                let a = picture(kept), b = picture(new)
                old = try Self.faces.indices.compactMap { i in
                    let difference = try LookComparison.difference(a, b, in: Self.place(i), of: Self.size)
                    return difference > 0.05 ? "\(Self.faces[i]) \(difference)" : nil
                }
                if old.isEmpty { break }
            }
            XCTAssertEqual(old, [], "after \(name), these dials still show something old")
        }
    }
}
