import SwiftUI

/// The Driving window. So far: the three main dials and the shift lights.
struct DrivingWindow: View {
    @State var model: DashboardModel
    /// Off when a test steps the drive itself.
    var runs = true
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    /// Main dials in design pixels: left edge, top edge, diameter.
    private static let left = (x: 49.91, y: 103.12, d: 210.72), centre = (x: 290.78, y: 28.78, d: 282.55), right = (x: 606.0, y: 103.12, d: 210.72)
    /// The web design enlarges the whole group by this much, rims and shadows included.
    private static let enlarged = 1.035

    var body: some View {
        GeometryReader { screen in
            let area = ConsolePage.frame(in: CGRect(origin: .zero, size: screen.size)), px = area.width / ConsolePage.canvas.width
            ZStack(alignment: .topLeading) {
                Faceplate(px: px)
                ZStack(alignment: .topLeading) {
                    place(Self.left, px) { SpeedDial(model: model) }
                    place(Self.right, px) { GForceDial(model: model) }
                    place(Self.centre, px) { TachDial(model: model) }
                    let width = Self.centre.d * Self.enlarged * px
                    ShiftLights(lamps: model.shown.lamps)
                        .equatable()
                        .frame(width: width)
                        .offset(x: Self.centre.x * px, y: Self.centre.y * px - width * ShiftLights.rise / 300)
                }
                .offset(x: area.minX, y: area.minY)
            }
        }
        .environment(\.colorScheme, .dark)
        .onChange(of: reducesMotion, initial: true) { model.reducesMotion = reducesMotion }
        .onChange(of: scenePhase, initial: true) { runs && scenePhase == .active ? model.start() : model.stop() }
        .onDisappear { model.stop() }
    }

    private func place(_ spot: (x: Double, y: Double, d: Double), _ px: CGFloat, @ViewBuilder face: () -> some View) -> some View {
        let middle = spot.x + spot.d * Self.enlarged / 2
        return DialFrame(diameter: spot.d, light: model.light, shift: (middle / ConsolePage.canvas.width - 0.5) * 2, isMoving: model.isMoving, face: face)
            .environment(\.designPixel, px * Self.enlarged)
            .offset(x: spot.x * px, y: spot.y * px)
    }
}

/// Brushed satin aluminium, lit from above.
private struct Faceplate: View {
    let px: CGFloat
    var body: some View {
        Canvas(opaque: true) { c, size in
            let all = Path(CGRect(origin: .zero, size: size)), w = size.width, h = size.height
            c.fill(all, with: .color(Color(hex: 0x25282a)))
            // The brushing: three fine lines, repeated from the bottom up.
            var y = h
            while y > 0 {
                for (from, to, color) in [(0, 0.5, Color.white.opacity(0.022)), (0.5, 1.3, .black.opacity(0.03)), (1.3, 2.9, .white.opacity(0.008))] {
                    c.fill(Path(CGRect(x: 0, y: y - to * px, width: w, height: (to - from) * px)), with: .color(color))
                }
                y -= 2.9 * px
            }
            func stops(_ base: Color, _ list: [(Double, Double)]) -> Gradient { Gradient(stops: list.map { .init(color: base.opacity($0.0), location: $0.1) }) }
            c.fill(all, with: .linearGradient(stops(.white, [(0, 0), (0.028, 0.3), (0.04, 0.48), (0.02, 0.66), (0, 1)]), startPoint: .zero, endPoint: CGPoint(x: w, y: 0)))
            c.fill(all, with: .linearGradient(stops(.white, [(0.055, 0), (0.012, 0.22), (0, 0.45)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            c.fill(all, with: .linearGradient(stops(.black, [(0, 0.45), (0.1, 0.78), (0.2, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            c.translateBy(x: w * 0.5, y: h * 0.44)
            c.scaleBy(x: w * 0.78, y: h * 0.92)
            c.fill(Path(CGRect(x: -2, y: -2, width: 4, height: 4)), with: .radialGradient(stops(.black, [(0, 0.52), (0.34, 1)]), center: .zero, startRadius: 0, endRadius: 1))
        }
        .accessibilityHidden(true)
    }
}
