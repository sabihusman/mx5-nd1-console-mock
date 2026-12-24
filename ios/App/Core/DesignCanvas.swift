import Foundation

/// The dash is drawn on one fixed canvas and scaled to fit the phone; it never reflows.
enum DesignCanvas {
    static let size = CGSize(width: 874, height: 402)

    /// Largest canvas-shaped rectangle centred in the screen.
    static func frame(in bounds: CGRect) -> CGRect {
        let scale = min(bounds.width / size.width, bounds.height / size.height)
        let fitted = CGSize(width: size.width * scale, height: size.height * scale)
        return CGRect(x: bounds.midX - fitted.width / 2, y: bounds.midY - fitted.height / 2, width: fitted.width, height: fitted.height)
    }
}
