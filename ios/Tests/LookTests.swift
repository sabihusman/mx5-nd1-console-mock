import SwiftUI
import XCTest
@testable import MX5Console

/// The native windows against the web page, in the Dark theme.
final class LookTests: LookComparison {
    func testDriving() async throws {
        try await together([
            { try await self.compare(frames: 1100, name: "still") },
            { try await self.compare(frames: 172, name: "shift", mustCue: true) },
            { try await self.compare(frames: 190, name: "clutch") },
            { try await self.compare(frames: 2500, name: "cruise") },
        ])
    }
    func testOtherWindows() async throws {
        try await together([
            { try await self.compare(frames: 172, name: "engine", window: .engine) },
            { try await self.compare(frames: 2500, name: "session", window: .session) },
            { try await self.compare(frames: 2500, name: "dynamics", window: .dynamics) },
            { try await self.compare(frames: 700, name: "braking", window: .dynamics) },
            { try await self.compare(frames: 172, name: "school", window: .school) },
            // Each mode restarts the drive, so the frames after the change are what is compared.
            { try await self.compare(frames: 400, name: "school-perf", window: .school, mode: .perf) },
            { try await self.compare(frames: 400, name: "school-eco", window: .school, mode: .eco) },
        ])
    }
    func testWarnings() async throws {
        try await together([
            { try await self.compare(frames: 172, name: "warn-coolant", window: .engine, warning: .coolant) },
            { try await self.compare(frames: 172, name: "warn-voltage", window: .session, warning: .voltage) },
            { try await self.compare(frames: 172, name: "warn-drive", warning: .voltage) },
        ])
    }
    /// Partway through a turn, in both directions and both sizes.
    func testDialTurning() async throws {
        try await together([
            { try await self.compare(frames: 172, name: "roll-left", touch: .drag(.left, by: CGSize(width: -80, height: 0), hold: false)) },
            { try await self.compare(frames: 172, name: "roll-centre", touch: .drag(.center, by: CGSize(width: 150, height: 0), hold: false)) },
            { try await self.compare(frames: 172, name: "roll-small", touch: .drag(.miniRight, by: CGSize(width: 30, height: 0), hold: false)) },
        ])
    }
    func testEnlarged() async throws {
        try await together([
            { try await self.compare(frames: 172, name: "large-speed", touch: .tap(.slot(.left))) },
            { try await self.compare(frames: 172, name: "large-trip", touch: .tap(.slot(.miniLeft))) },
            { try await self.compare(frames: 172, name: "large-steer", window: .dynamics, touch: .tap(.gauge(.steer))) },
            { try await self.compare(frames: 172, name: "large-score", window: .school, touch: .tap(.score)) },
        ])
    }
    func testCarrying() async throws { try await compare(frames: 172, name: "carry", touch: .drag(.right, by: CGSize(width: -260, height: -30), hold: true)) }

    func testOtherDialsInDrivingSlots() async throws {
        try await together(Self.otherSlots.map { name, slots in { try await self.compare(frames: 172, name: name, slots: slots) } })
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
            let canvas = DesignCanvas.frame(in: CGRect(origin: .zero, size: size))
            let other = UIGraphicsImageRenderer(size: canvas.size).image { _ in whole.draw(at: CGPoint(x: -canvas.minX, y: -canvas.minY)) }
            for (dial, area) in Self.parts(of: .drive) { let d = try Self.difference(reference, other, in: area); print("LOOK \(Int(size.width)) \(dial) \(String(format: "%.2f", d))"); // The metal's grain never lines up between two sizes. Buttons and dots are small, so half a pixel of rounding counts for more. A missing one scores 10.
                XCTAssertLessThan(d, Self.edges[dial] == nil ? 3 : 4.5, "\(size) \(dial)") }
        }
        // The one supported shape that is taller than the design.
        try save(try await picture(of: model, size: CGSize(width: 667, height: 375)), "size-se")
    }
}

/// The same in the Light theme.
final class LightLookTests: LookComparison {
    func testLightDriving() async throws {
        try await together([
            { try await self.compare(frames: 1100, name: "light-still", theme: .light) },
            { try await self.compare(frames: 172, name: "light-shift", theme: .light, mustCue: true) },
            { try await self.compare(frames: 190, name: "light-clutch", theme: .light) },
        ])
    }
    func testLightWindows() async throws {
        try await together([
            { try await self.compare(frames: 2500, name: "light-engine", window: .engine, theme: .light) },
            { try await self.compare(frames: 2500, name: "light-session", window: .session, theme: .light) },
            { try await self.compare(frames: 700, name: "light-dynamics", window: .dynamics, theme: .light) },
        ] + [DriveMode.city, .eco, .perf].map { mode in { try await self.compare(frames: 400, name: "light-school-\(mode.rawValue)", window: .school, mode: mode, theme: .light) } })
    }
    func testLightEnlarged() async throws { try await compare(frames: 172, name: "light-large", touch: .tap(.slot(.center)), theme: .light) }
    func testLightOtherSlots() async throws {
        try await together(Self.otherSlots.map { name, slots in { try await self.compare(frames: 172, name: "light-\(name)", slots: slots, theme: .light) } })
    }
}
