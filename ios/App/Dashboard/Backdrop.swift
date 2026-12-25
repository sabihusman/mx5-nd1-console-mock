import SwiftUI

/// What the faceplate is made of, chosen in the settings. Each has a dark and a light finish; Soul Red is red in both.
enum Backdrop: String, CaseIterable, Identifiable {
    case matte, suede, soulRed
    static let usual = Backdrop.matte

    var id: Self { self }
    var name: String {
        switch self {
        case .matte: "Matte"
        case .suede: "Suede"
        case .soulRed: "Soul Red Metallic"
        }
    }

    /// For what is printed straight onto it: Soul Red needs the dark theme's pale lettering in both themes.
    func lettering(_ theme: Theme) -> ColorScheme { theme == .light && self != .soulRed ? .light : .dark }

    /// As large as the largest iPhone's screen, with one dot for each of its pixels. `Tools/MakeBackgrounds.swift` draws them.
    func picture(_ theme: Theme) -> CGImage? {
        Bundle.main.path(forResource: rawValue.prefix(1).uppercased() + rawValue.dropFirst() + theme.rawValue.capitalized, ofType: "heic").flatMap { UIImage(contentsOfFile: $0)?.cgImage }
    }

    /// A small piece of it at its real size, for the settings.
    func swatch(_ theme: Theme, width: Int, height: Int) async -> CGImage? {
        await Task.detached(priority: .userInitiated) {
            guard let whole = picture(theme),
                  let page = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: whole.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return nil }
            page.draw(whole, in: CGRect(x: 0, y: height - whole.height, width: whole.width, height: whole.height))
            return page.makeImage()
        }.value
    }
}

/// The dash behind the dials, lit from above.
struct Faceplate: View, Equatable {
    let backdrop: Backdrop
    let theme: Theme
    @Environment(\.displayScale) private var scale

    nonisolated static func == (a: Self, b: Self) -> Bool { a.backdrop == b.backdrop && a.theme == b.theme }

    var body: some View {
        Canvas(opaque: true) { c, size in
            let all = Path(CGRect(origin: .zero, size: size)), w = size.width, h = size.height
            if let picture = backdrop.picture(theme) {
                c.fill(all, with: .tiledImage(Image(decorative: picture, scale: scale)))
            }
            if backdrop == .soulRed { return } // its colour changes with the light, so the light is part of the picture
            func stops(_ base: Color, _ list: [(Double, Double)]) -> Gradient { Gradient(stops: list.map { .init(color: base.opacity($0.0), location: $0.1) }) }
            if theme == .light {
                c.fill(all, with: .linearGradient(stops(.white, [(0.3, 0), (0, 0.4)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                c.fill(all, with: .linearGradient(stops(.black, [(0, 0.4), (0.05, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            } else {
                c.fill(all, with: .linearGradient(stops(.white, [(0, 0), (0.028, 0.3), (0.04, 0.48), (0.02, 0.66), (0, 1)]), startPoint: .zero, endPoint: CGPoint(x: w, y: 0)))
                c.fill(all, with: .linearGradient(stops(.white, [(0.055, 0), (0.012, 0.22), (0, 0.45)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
                c.fill(all, with: .linearGradient(stops(.black, [(0, 0.45), (0.1, 0.78), (0.2, 1)]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h)))
            }
            c.translateBy(x: w * 0.5, y: h * 0.44)
            c.scaleBy(x: w * 0.78, y: h * 0.92)
            c.fill(Path(CGRect(x: -2, y: -2, width: 4, height: 4)), with: .radialGradient(theme == .light ? stops(Color(hex: 0x3c423e), [(0, 0.55), (0.16, 1)]) : stops(.black, [(0, 0.52), (0.34, 1)]), center: .zero, startRadius: 0, endRadius: 1))
        }
        .accessibilityHidden(true)
    }
}

/// The settings' choice of materials, each shown as a piece of the real thing.
struct BackdropPicker: View {
    @Binding var choice: Backdrop
    let theme: Theme

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14, alignment: .top), count: 3), spacing: 14) {
            ForEach(Backdrop.allCases) { backdrop in
                let isChosen = backdrop == choice
                Button { choice = backdrop } label: {
                    VStack(spacing: 6) {
                        Swatch(backdrop: backdrop, theme: theme)
                            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(isChosen ? SettingsPanel.accent : .primary.opacity(0.18), lineWidth: isChosen ? 3 : 1) }
                            .overlay(alignment: .topTrailing) {
                                if isChosen { Image(systemName: "checkmark.circle.fill").font(.title3).symbolRenderingMode(.palette).foregroundStyle(SettingsPanel.row, SettingsPanel.accent).padding(8) }
                            }
                        Text(backdrop.name).font(.subheadline).fontWeight(isChosen ? .semibold : .regular).multilineTextAlignment(.center)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(backdrop.name)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 8)
    }

    private struct Swatch: View {
        static let height = 84.0
        let backdrop: Backdrop
        let theme: Theme
        @State private var picture: CGImage?
        @Environment(\.displayScale) private var scale

        var body: some View {
            Color(dark: 0x25282a, light: 0xd8d8d3)
                .overlay(alignment: .topLeading) { if let picture { Image(decorative: picture, scale: scale) } }
                .frame(height: Self.height)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                // Wide enough for a third of the widest iPhone.
                .task(id: theme) { picture = await backdrop.swatch(theme, width: Int(320 * scale), height: Int(Self.height * scale)) }
        }
    }
}
