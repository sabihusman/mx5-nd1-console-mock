// Draws the app icon, a tachometer in the dashboard's palette. Run: swift Tools/make-icon.swift <output.png>
import AppKit

let side = 1024, c = CGFloat(side) / 2
let ctx = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
func rgb(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}
/// Degrees clockwise from the top, as on the dashboard's dials.
func point(_ r: CGFloat, _ deg: CGFloat) -> CGPoint { CGPoint(x: c + r * sin(deg * .pi / 180), y: c + r * cos(deg * .pi / 180)) }
func disc(_ r: CGFloat, _ hex: Int) {
    ctx.setFillColor(rgb(hex)); ctx.fillEllipse(in: CGRect(x: c - r, y: c - r, width: 2 * r, height: 2 * r))
}
ctx.setFillColor(rgb(0x25282a)); ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
disc(430, 0x656e6e); disc(414, 0x151a1c); disc(396, 0x0a0d0e)
let start: CGFloat = -136, sweep: CGFloat = 272
for i in 0...16 {
    let major = i % 2 == 0, angle = start + sweep * CGFloat(i) / 16
    ctx.setStrokeColor(rgb(i >= 14 ? 0xb72824 : 0xfee678)); ctx.setLineWidth(major ? 20 : 9)
    ctx.move(to: point(major ? 292 : 320, angle)); ctx.addLine(to: point(360, angle)); ctx.strokePath()
}
let needle: CGFloat = start + sweep * 4.6 / 8
ctx.setFillColor(rgb(0xfc9f51))
ctx.move(to: point(300, needle)); ctx.addLine(to: point(22, needle + 90)); ctx.addLine(to: point(70, needle + 180)); ctx.addLine(to: point(22, needle - 90))
ctx.closePath(); ctx.fillPath()
disc(58, 0x656e6e); disc(52, 0x080808)
let png = NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
