import SwiftUI
import XCTest
@testable import MX5Console

/// The backgrounds that the settings offer.
@MainActor
final class BackdropTests: XCTestCase {
    /// The largest iPhone's screen, 956 x 440 points.
    private let largest = (width: 2868, height: 1320)

    func testEachCoversTheLargestScreenDotForDot() throws {
        for backdrop in Backdrop.allCases {
            for theme in [Theme.dark, .light] {
                let picture = try XCTUnwrap(backdrop.picture(theme), "\(backdrop) \(theme)")
                XCTAssertGreaterThanOrEqual(picture.width, largest.width, "\(backdrop) \(theme)")
                XCTAssertGreaterThanOrEqual(picture.height, largest.height, "\(backdrop) \(theme)")
            }
        }
    }

    /// The readings along the bottom are printed straight onto it. The web design's own metal gives them at least 4.2.
    func testLetteringStaysReadable() throws {
        for theme in [Theme.dark, .light] {
            for backdrop in Backdrop.allCases {
                let renderer = ImageRenderer(content: Faceplate(backdrop: backdrop, theme: theme).frame(width: 874, height: 402))
                renderer.scale = 3
                let strip = try XCTUnwrap(renderer.cgImage?.cropping(to: CGRect(x: 480, y: 1060, width: 1660, height: 110)))
                let isLight = backdrop.lettering(theme) == .light
                // Where the background comes closest to the lettering.
                let places = Self.brightness(of: strip).sorted(), hard = isLight ? places[places.count / 20] : places[places.count * 19 / 20]
                for (name, color) in [("label", isLight ? 0x454d47 : 0xa9b1aa), ("reading", isLight ? 0x18181a : 0xe6eadf), ("clutch", isLight ? 0x286044 : 0x60b788)] {
                    let ink = Self.brightness(color), contrast = (max(ink, hard) + 0.05) / (min(ink, hard) + 0.05)
                    XCTAssertGreaterThan(contrast, 4.2, "\(backdrop) \(theme): \(name)")
                }
            }
        }
    }

    /// Averaged over squares about as thick as a letter's stroke.
    private static func brightness(of picture: CGImage) -> [Double] {
        let w = picture.width / 5, h = picture.height / 5
        var dots = [UInt8](repeating: 0, count: w * h * 4)
        dots.withUnsafeMutableBytes {
            let page = CGContext(data: $0.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
            page.interpolationQuality = .high
            page.draw(picture, in: CGRect(x: 0, y: 0, width: w, height: h))
        }
        return stride(from: 0, to: dots.count, by: 4).map { brightness(Int(dots[$0]) << 16 | Int(dots[$0 + 1]) << 8 | Int(dots[$0 + 2])) }
    }
    private static func brightness(_ color: Int) -> Double {
        func part(_ shift: Int) -> Double { let v = Double(color >> shift & 255) / 255; return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0)
    }

    /// Drive School's mode names and table headings sit near the top, where the red is brightest.
    func testDriveSchoolStaysReadableOnSoulRed() throws {
        for theme in [Theme.dark, .light] {
            let picture = try XCTUnwrap(Backdrop.soulRed.picture(theme))
            for (part, inks) in [(CGRect(x: 1340, y: 60, width: 460, height: 90), [0xf4e3df, 0xb9f5d3, 0xfee678, 0xffffff]), (CGRect(x: 1208, y: 350, width: 1230, height: 60), [0xf4e3df])] {
                let places = Self.brightness(of: try XCTUnwrap(picture.cropping(to: part))).sorted(), hard = places[places.count * 19 / 20]
                for ink in inks { XCTAssertGreaterThan((Self.brightness(ink) + 0.05) / (hard + 0.05), 4.2, "\(theme) \(String(ink, radix: 16))") }
            }
        }
    }

    /// It is red in both themes, and keeps the pure reds that only a wide-colour screen can show.
    func testSoulRedIsRedInEitherTheme() throws {
        for theme in [Theme.dark, .light] {
            XCTAssertEqual(Backdrop.soulRed.lettering(theme), .dark)
            XCTAssertEqual(try XCTUnwrap(Backdrop.soulRed.picture(theme)).colorSpace?.name, CGColorSpace.displayP3, "\(theme)")
        }
        XCTAssertEqual(Backdrop.matte.lettering(.light), .light)
    }

    func testSwatchesAreSmall() async throws {
        for backdrop in Backdrop.allCases {
            let picture = await backdrop.swatch(.dark, width: 300, height: 90), swatch = try XCTUnwrap(picture)
            XCTAssertEqual([swatch.width, swatch.height], [300, 90])
        }
    }
}
