// Draws the app's backgrounds. Run from the repository's folder:
//   swiftc -O ios/Tools/MakeBackgrounds.swift -o /tmp/make-backgrounds && /tmp/make-backgrounds ios/App/Backgrounds
// Each is as large as the largest iPhone's screen, one dot to a pixel. Smaller phones show the top left part of it.
import Foundation
import ImageIO
import UniformTypeIdentifiers

let width = 2868, height = 1320
typealias RGB = SIMD3<Float>

// MARK: Numbers that look random but are the same every time

@inline(__always) func scatter(_ x: Int, _ y: Int, _ seed: UInt32) -> UInt32 {
    var h = UInt32(truncatingIfNeeded: x) &* 0x9e37_79b1 ^ UInt32(truncatingIfNeeded: y) &* 0x85eb_ca77 ^ seed &* 0xc2b2_ae3d
    h ^= h >> 15; h = h &* 0x2c1b_3c6d; h ^= h >> 12; h = h &* 0x297a_2d39; h ^= h >> 15
    return h
}
/// 0 to 1.
@inline(__always) func share(_ x: Int, _ y: Int, _ seed: UInt32) -> Float { Float(scatter(x, y, seed) >> 8) / Float(1 << 24) }
@inline(__always) func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }

/// Smooth hills and valleys about one unit across, -1 to 1.
@inline(__always) func hills(_ x: Float, _ y: Float, _ seed: UInt32) -> Float {
    let fx = x.rounded(.down), fy = y.rounded(.down), ix = Int(fx), iy = Int(fy), u = x - fx, v = y - fy
    @inline(__always) func corner(_ dx: Int, _ dy: Int) -> Float {
        let h = scatter(ix + dx, iy + dy, seed), a = Float(h & 0xffff) / 65536 * 2 * .pi
        return cos(a) * (u - Float(dx)) + sin(a) * (v - Float(dy))
    }
    let su = u * u * u * (u * (u * 6 - 15) + 10), sv = v * v * v * (v * (v * 6 - 15) + 10)
    return 1.5 * mix(mix(corner(0, 0), corner(1, 0), su), mix(corner(0, 1), corner(1, 1), su), sv)
}
func cloud(_ x: Float, _ y: Float, _ seed: UInt32, layers: Int) -> Float {
    var sum: Float = 0, size: Float = 1, strength: Float = 0.5
    for i in 0..<layers { sum += strength * hills(x * size, y * size, seed + UInt32(i)); size *= 2.03; strength *= 0.5 }
    return sum
}
// MARK: Pictures

/// One value for each dot, worked out on all of the processor's cores.
struct Field {
    let w, h: Int
    var v: [Float]
    init(_ w: Int, _ h: Int, _ f: @escaping (Int, Int) -> Float) {
        (self.w, self.h) = (w, h)
        v = [Float](unsafeUninitializedCapacity: w * h) { out, n in
            let p = out.baseAddress!
            DispatchQueue.concurrentPerform(iterations: h) { y in for x in 0..<w { p[y * w + x] = f(x, y) } }
            n = w * h
        }
    }
    @inline(__always) subscript(_ x: Int, _ y: Int) -> Float { v.withUnsafeBufferPointer { $0[min(h - 1, max(0, y)) * w + min(w - 1, max(0, x))] } }
}

func save(_ name: String, _ folder: String, fine: Int = 1, space: CFString = CGColorSpace.sRGB, _ colour: @escaping (Int, Int) -> RGB) {
    var pixels = [UInt8](repeating: 255, count: width * height * 4)
    pixels.withUnsafeMutableBufferPointer { out in
        let p = out.baseAddress!
        DispatchQueue.concurrentPerform(iterations: height) { y in
            for x in 0..<width {
                var sum = RGB(repeating: 0)
                for j in 0..<fine { for i in 0..<fine { sum += colour(x * fine + i, y * fine + j) } }
                sum /= Float(fine * fine)
                // A little noise in place of rounding, so that slow changes do not show as bands.
                let noise = share(x, y, 901) + share(x, y, 902) - 0.5
                for c in 0..<3 { p[(y * width + x) * 4 + c] = UInt8(min(255, max(0, sum[c] + noise))) }
            }
        }
    }
    let image = pixels.withUnsafeMutableBytes { CGContext(data: $0.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpace(name: space)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()! }
    let file = CGImageDestinationCreateWithURL(URL(fileURLWithPath: "\(folder)/\(name).heic") as CFURL, UTType.heic.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(file, image, [kCGImageDestinationLossyCompressionQuality: 0.9] as CFDictionary)
    precondition(CGImageDestinationFinalize(file))
    print(name)
}

/// Light from above and in front, as on the rims of the dials.
let sun = simd_normalize(RGB(-0.12, -0.7, 0.9)), half = simd_normalize(sun + RGB(0, 0, 1))
@inline(__always) func simd_normalize(_ a: RGB) -> RGB { a / (a * a).sum().squareRoot() }
@inline(__always) func dot(_ a: RGB, _ b: RGB) -> Float { (a * b).sum() }

/// The light on a surface with bumps: 1 where it is flat, and how much of the lamp it mirrors.
@inline(__always) func lit(_ f: Field, _ x: Int, _ y: Int, depth: Float, shine: Float) -> (light: Float, glint: Float) {
    let n = simd_normalize(RGB((f[x - 1, y] - f[x + 1, y]) * depth, (f[x, y - 1] - f[x, y + 1]) * depth, 1))
    return (max(0, dot(n, sun)) / sun.z, pow(max(0, dot(n, half)), shine))
}

// MARK: The materials

/// Suede: very short fibres, with soft patches where they were last brushed the other way.
func suede(_ folder: String) {
    let speck = Field(width, height) { x, y in share(x, y, 81) + share(x, y, 82) - 1 }
    func brushed(_ x: Float, _ y: Float) -> Float { cloud(x / 330 + 0.4 * hills(x / 210, y / 160, 94), y / 210, 91, layers: 4) }
    let nap = Field(width, height) { x, y in
        let angle = 1.2 + 1.3 * brushed(Float(x), Float(y)) + 1.5 * hills(Float(x) / 5, Float(y) / 5, 95), dx = cos(angle), dy = sin(angle)
        var sum: Float = 0
        for k in -2...2 { sum += (1 - abs(Float(k)) / 3.2) * speck[x + Int((dx * Float(k)).rounded()), y + Int((dy * Float(k)).rounded())] }
        return sum / 1.55
    }
    for (name, base, fibre, brush) in [("SuedeDark", RGB(42, 43, 45), Float(12), Float(0.26)), ("SuedeLight", RGB(214, 213, 208), 13, 0.05)] {
        save(name, folder) { x, y in
            let fx = Float(x), fy = Float(y), lay = brushed(fx, fy) + 0.45 * cloud(fx / 10, fy / 8, 97, layers: 3)
            return base * (1 + brush * lay) + RGB(repeating: fibre * nap[x, y])
        }
    }
}

/// A fine, even, soft-touch surface.
func matte(_ folder: String) {
    let fine = 2, grain = Field(width * fine, height * fine) { px, py in
        let x = Float(px) / Float(fine), y = Float(py) / Float(fine)
        return hills(x / 3.1, y / 3.1, 101) + 0.6 * hills(x / 1.7, y / 1.7, 103)
    }
    for (name, base, strength) in [("MatteDark", RGB(35, 37, 39), Float(0.34)), ("MatteLight", RGB(217, 217, 212), 0.085)] {
        save(name, folder, fine: fine) { x, y in base * mix(1, lit(grain, x, y, depth: 0.9, shine: 1).light, strength) }
    }
}

/// Mazda's Soul Red Metallic, built up the way the paint is. A pixel is 55 microns wide, so there is room for four by four
/// flakes of 14 microns, their real size, and three lie on top of each other. Each is a tiny mirror with a tilt of its own.
/// Together they make the bright band where the panel faces the light, and the odd one that catches it exactly sparkles.
/// The light goes through the red layer on its way in and again on its way out: further where the panel turns away.
func soulRed(_ folder: String) {
    for (name, lamp) in [("SoulRedDark", Float(0.46)), ("SoulRedLight", 0.68)] {
        save(name, folder, space: CGColorSpace.displayP3) { x, y in
            let light = soulRedLight(lamp, x, y)
            return 255 * RGB(encoded(light.x), encoded(light.y), encoded(light.z))
        }
    }
}
@inline(__always) func encoded(_ v: Float) -> Float { let c = min(1, max(0, v)); return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1 / 2.4) - 0.055 }
/// How a strong light is taken back so that it never clips.
@inline(__always) func soft(_ v: Float) -> Float { v < 0.6 ? v : 0.6 + 0.4 * (1 - exp(-(v - 0.6) / 0.4)) }

func soulRedLight(_ lamp: Float, _ px: Int, _ py: Int) -> RGB {
    /// How far the flakes lie from flat, in degrees.
    let tilt: Float = 6.5
    /// What is left of red, green and blue after once through the red layer, straight down.
    let layer = RGB(0.93, 0.075, 0.115)
    /// What the pigment itself scatters back, whichever way the panel faces.
    let glow = 0.055 * RGB(1, 0.045, 0.075)
    let x = Float(px), y = Float(py)
    let across = x / 2622 - 0.5, down = y / 1206
    // The panel is curved like a front wing: it faces the light along a crest near the top and turns away below it.
    let crest = 0.085 + 0.16 * across * across - 0.03 * across, below = down - crest
    let turn = below > 0 ? 34 * (1 - exp(-below / 0.62)) : 55 * below
    // Lacquer is never quite flat.
    let ripple = 0.35 * hills(x / 95, y / 80, 141) + 0.16 * hills(x / 37, y / 33, 142)
    let slope = turn + ripple, slant = 7 * across + 0.3 * hills(x / 90, y / 95, 143)
    let sine = sin(abs(slope) * .pi / 180) / 1.5, way = 2 / (1 - sine * sine).squareRoot()

    var shine: Float = 0
    for j in 0..<4 { for i in 0..<4 {
        var strength: Float = 1
        for deep in 0..<3 {
            let h = scatter(px * 4 + i, py * 4 + j, 151 + UInt32(deep)), g = scatter(px * 4 + i, py * 4 + j, 161 + UInt32(deep))
            // Two tilts, spread evenly round the flat.
            let far = tilt * (-2 * log(max(1e-6, Float(h >> 8) / Float(1 << 24)))).squareRoot(), turned = Float(g >> 8) / Float(1 << 24) * 2 * .pi
            let a = far * cos(turned) + slope, b = far * sin(turned) + slant, off = a * a + b * b
            // A wide soft light and the small bright lamp in it.
            shine += strength * (0.8 * exp(-off / (2 * 30)) + 13 * exp(-off / (2 * 0.35)) + 0.11 * exp(-off / (2 * 420)))
            strength *= 0.42
        }
    } }
    shine /= 16
    let through = RGB(pow(layer.x, way), pow(layer.y, way), pow(layer.z, way))
    // The clear coat mirrors a little of the light itself, uncoloured.
    let gloss = 0.006 * exp(-(slope * slope) / (2 * 14)) + 0.0012
    let pigment = glow * (0.35 + 0.65 * cos(min(80, abs(slope) * 1.6) * .pi / 180))
    let all = lamp * (shine * through + pigment + RGB(repeating: gloss))
    return RGB(soft(all.x), soft(all.y), soft(all.z))
}

let folder = CommandLine.arguments.dropFirst().first ?? ".", only = CommandLine.arguments.dropFirst(2).first
for (name, make) in [("matte", matte), ("suede", suede), ("soulred", soulRed)] where only == nil || only == name { make(folder) }
