import CoreGraphics

/// The grain of brushed metal: fine scratches of uneven length and strength, all running left to right.
/// Worked out once, one dot to a screen pixel, then repeated across the faceplate. The same every time.
enum BrushedMetal {
    static let width = 1024, height = 768

    /// Lighter scratches are white and darker ones black; how strong they look is up to whoever draws them.
    static let grain: CGImage? = {
        var random = Scatter()
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        // Hairlines, longer strokes, and a slow change in tone from one band to the next.
        var strokes = [Float](repeating: 0, count: width)
        for y in 0..<height {
            let fine = row(length: 36, &random), long = row(length: 230, &random), tone = random.next() * 0.35
            // A long stroke is thicker than one line, so part of it carries on in the next.
            for x in 0..<width { strokes[x] = strokes[x] * 0.55 + long[x] * 0.8 }
            for x in 0..<width {
                let value = max(-1, min(1, 0.36 * fine[x] + 0.4 * strokes[x] + tone * 0.5)), alpha = UInt8(abs(value) * 255), i = (y * width + x) * 4
                if value > 0 { pixels[i] = alpha; pixels[i + 1] = alpha; pixels[i + 2] = alpha }
                pixels[i + 3] = alpha
            }
        }
        return pixels.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage()
        }
    }()

    /// Random dots smeared sideways, joining up where the picture repeats.
    private static func row(length: Int, _ random: inout Scatter) -> [Float] {
        let dots = (0..<width).map { _ in random.next() }
        var sum = (0..<length).reduce(Float(0)) { $0 + dots[$1] }
        let scale = 1.3 / Float(length).squareRoot()
        return (0..<width).map { x in
            defer { sum += dots[(x + length) % width] - dots[x] }
            return sum * scale
        }
    }

    /// Always the same row of numbers between -1 and 1.
    struct Scatter {
        private var state: UInt32 = 2016
        mutating func next() -> Float {
            state = state &* 1_664_525 &+ 1_013_904_223
            return Float(state >> 8) / Float(1 << 23) - 1
        }
    }
}
