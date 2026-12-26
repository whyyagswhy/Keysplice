import AppKit
import SwiftUI
import XCTest

final class AppearanceTests: XCTestCase {
    @MainActor private func contrast(_ foreground: Color, on background: Color) throws -> Double {
        func luminance(_ color: Color) throws -> Double {
            let s = try XCTUnwrap(NSColor(color).usingColorSpace(.sRGB))
            func linear(_ c: CGFloat) -> Double {
                let t = Double(c)
                return t <= 0.04045 ? t / 12.92 : pow((t + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear(s.redComponent) + 0.7152 * linear(s.greenComponent) + 0.0722
                * linear(s.blueComponent)
        }
        let a = try luminance(foreground)
        let b = try luminance(background)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @MainActor func testCaptionsAndCueLettersAgainstBothFinishes() async throws {
        for scheme in [ColorScheme.light, .dark] {
            let palette = Finish(scheme)
            for color in [palette.ink, palette.muted] {
                XCTAssertGreaterThanOrEqual(try contrast(color, on: palette.shell), 4.5)
            }
            for color in [palette.ink, palette.cue] {
                XCTAssertGreaterThanOrEqual(try contrast(color, on: palette.key), 4.5)
            }
            for index in Keys.names.indices {
                let ratio = try contrast(palette.cueInk(index), on: palette.shell)
                XCTAssertGreaterThanOrEqual(ratio, 4.5, "\(scheme) cue \(Keys.names[index])")
                XCTAssertGreaterThanOrEqual(try contrast(palette.transient(index), on: palette.key), 3)
                XCTAssertGreaterThanOrEqual(try contrast(palette.transient(index), on: palette.shell), 3)
                XCTAssertGreaterThanOrEqual(try contrast(.black, on: Finish.accents[index]), 4.5)
            }
        }
    }
}
