import Accelerate
import CoreGraphics
import os

/// The brushed metal of the faceplate: scratches one screen pixel thick, of uneven length and strength, all running left
/// to right. Made once, as large as the screen, so that it is as sharp as the screen allows and never repeats.
enum BrushedMetal {
    /// The plain metal, and how far a scratch can go up or down from it. Every channel moves by the same amount: seeing
    /// through a scratch instead would round red, green and blue differently and tint it.
    struct Finish: Equatable {
        let red, green, blue, up, down: Float
        static let dark = Finish(red: 0x25, green: 0x28, blue: 0x2a, up: 34, down: 9)
        static let light = Finish(red: 0xd8, green: 0xd8, blue: 0xd3, up: 12, down: 26)
    }

    private struct Sheet { let width, height: Int, finish: Finish, picture: CGImage? }
    private static let known = OSAllocatedUnfairLock<Sheet?>(uncheckedState: nil)

    static func sheet(width: Int, height: Int, _ finish: Finish) -> CGImage? {
        known.withLockUnchecked { known in
            if let known, known.width == width, known.height == height, known.finish == finish { return known.picture }
            let new = Sheet(width: width, height: height, finish: finish, picture: make(width, height, finish))
            known = new
            return new.picture
        }
    }

    /// The same every time. Works on whole lines at once, because there are over three million dots.
    private static func make(_ width: Int, _ height: Int, _ finish: Finish) -> CGImage? {
        guard width > 0, height > 0 else { return nil }
        var random = Scatter(), tone: Float = 0
        // Wider than the screen, so that scratches can run off both ends.
        let margin = 1200, room = width + 2 * margin
        var line = [Float](repeating: 0, count: room), edge = line, one = line, up = line, down = line
        var pixels = [UInt8](repeating: 255, count: width * height * 4)
        for y in 0..<height {
            // A deep scratch has a dark lower edge, which falls in the next line.
            swap(&line, &edge)
            vDSP.fill(&edge, with: 0)
            strokes(&line, &one, length: 200...1100, strength: 0.3, &random)
            strokes(&line, &one, length: 24...200, strength: 0.42, &random)
            strokes(&line, &one, length: 6...50, strength: 0.26, &random)
            if random.next() > 0.6 { deep(&line, &edge, &one, &random) }
            tone = tone * 0.8 + random.next() * 0.09
            vDSP.add(tone, line, result: &line)
            // Up and down are not the same distance.
            vDSP.clip(line, to: 0...1, result: &up)
            vDSP.clip(line, to: -1...0, result: &down)
            vDSP.add(multiplication: (up, finish.up), multiplication: (down, finish.down), result: &line)
            vForce.nearestInteger(line, result: &line)
            for (channel, base) in [finish.red, finish.green, finish.blue].enumerated() {
                vDSP.add(base, line, result: &one)
                one.withUnsafeBufferPointer { from in
                    pixels.withUnsafeMutableBufferPointer { vDSP_vfixu8(from.baseAddress! + margin, 1, $0.baseAddress! + y * width * 4 + channel, 4, vDSP_Length(width)) }
                }
            }
            vDSP.fill(&line, with: 0)
        }
        return pixels.withUnsafeMutableBytes {
            CGContext(data: $0.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)?.makeImage()
        }
    }

    /// Fills a line with scratches end to end, each a little lighter or darker than the metal and running into the next.
    private static func strokes(_ line: inout [Float], _ one: inout [Float], length: ClosedRange<Int>, strength: Float, _ random: inout Scatter) {
        let room = line.count
        one.withUnsafeMutableBufferPointer { out in
            var x = 0, last: Float = 0
            while x < room {
                // Short ones are the most common.
                let share = random.share(), count = length.lowerBound + Int(share * share * Float(length.upperBound - length.lowerBound))
                var level = random.next() * strength, step = (level - last) / Float(min(40, count / 2))
                let ramp = min(room - x, min(40, count / 2)), rest = min(room - x, count) - ramp
                vDSP_vramp(&last, &step, out.baseAddress! + x, 1, vDSP_Length(ramp))
                if rest > 0 { vDSP_vfill(&level, out.baseAddress! + x + ramp, 1, vDSP_Length(rest)) }
                (x, last) = (x + count, level)
            }
        }
        vDSP.add(line, one, result: &line)
    }

    /// One scratch that stands out, fading in and out.
    private static func deep(_ line: inout [Float], _ edge: inout [Float], _ one: inout [Float], _ random: inout Scatter) {
        let third = 30 + Int(random.share() * 230), from = Int(random.share() * Float(line.count - 3 * third))
        var level = 0.25 + random.share() * 0.35, zero: Float = 0, up = level / Float(third), down = -up
        vDSP.fill(&one, with: 0)
        one.withUnsafeMutableBufferPointer {
            let start = $0.baseAddress! + from, count = vDSP_Length(third)
            vDSP_vramp(&zero, &up, start, 1, count)
            vDSP_vfill(&level, start + third, 1, count)
            vDSP_vramp(&level, &down, start + 2 * third, 1, count)
        }
        vDSP.add(line, one, result: &line)
        vDSP.negative(one, result: &edge)
    }

    /// Always the same row of numbers.
    struct Scatter {
        private var state: UInt32 = 2016
        /// Between -1 and 1.
        mutating func next() -> Float {
            state = state &* 1_664_525 &+ 1_013_904_223
            return Float(state >> 8) / Float(1 << 23) - 1
        }
        /// Between 0 and 1.
        mutating func share() -> Float { (next() + 1) / 2 }
    }
}
