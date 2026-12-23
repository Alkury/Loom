#if LOOM_PORTABLE
import Foundation
import LoomCore

public extension LoomColor {
    static func loomSRGB(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> LoomColor {
        #if canImport(CoreGraphics)
        LoomColorSpace(name: LoomColorSpace.sRGB).flatMap { LoomColor(colorSpace: $0, components: [red, green, blue, alpha]) } ?? LoomColor(red: red, green: green, blue: blue, alpha: alpha)
        #else
        LoomColor(red: red, green: green, blue: blue, alpha: alpha)
        #endif
    }

    package static func loomRGB(_ hex: UInt32, _ alpha: CGFloat = 1) -> LoomColor {
        loomSRGB(red: CGFloat((hex >> 16) & 0xff) / 255, green: CGFloat((hex >> 8) & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
}

extension LoomTheme {
    public static func systemColors(dark: Bool) -> [String: LoomColor] {
        LoomThemeBackendPolicy.systemColors(blue: rgb(dark ? 0x0a84ff : 0x007aff), teal: rgb(dark ? 0x40c8e0 : 0x30b0c7),
                                            orange: rgb(dark ? 0xff9f0a : 0xff9500), yellow: rgb(dark ? 0xffd60a : 0xffcc00))
    }

    static func srgbComponents(_ color: LoomColor) -> [Double]? {
        #if canImport(CoreGraphics)
        guard let space = LoomColorSpace(name: LoomColorSpace.sRGB), let parts = color.converted(to: space, intent: .defaultIntent, options: nil)?.components, parts.count == 4 else { return nil }
        return parts.map { Double($0) }
        #else
        [Double(color.red), Double(color.green), Double(color.blue), Double(color.alpha)]
        #endif
    }

    static func brightness(_ color: LoomColor, _ amount: CGFloat) -> LoomColor? {
        guard let c = srgbComponents(color) else { return nil }
        let look = LoomHSBColor(red: c[0], green: c[1], blue: c[2])
        let brightness = Double(LoomThemeBackendPolicy.brightness(CGFloat(look.brightness), amount: amount))
        let rgb = LoomHSBColor(hue: look.hue, saturation: look.saturation, brightness: max(0, min(1, brightness))).rgb
        return srgb([rgb.red, rgb.green, rgb.blue, c[3]])
    }

    static func mixed(_ from: LoomColor, _ to: LoomColor, _ fraction: CGFloat) -> LoomColor? {
        guard let a = srgbComponents(from), let b = srgbComponents(to) else { return nil }
        return srgb(ColorRef.blendedComponents(a, b, Double(fraction)))
    }

    static func mixedHSB(_ from: [Double], _ to: [Double], _ fraction: Double) -> LoomColor? {
        srgb(ColorRef.blendedHSBComponents(from, to, fraction))
    }

    private static func srgb(_ c: [Double]) -> LoomColor {
        .loomSRGB(red: CGFloat(c[0]), green: CGFloat(c[1]), blue: CGFloat(c[2]), alpha: CGFloat(c[3]))
    }
}

extension LoomFont {
    var hasItalicDescriptor: Bool { isItalic }
}
#endif
