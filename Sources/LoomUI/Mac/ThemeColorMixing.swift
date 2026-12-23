import CoreGraphics
import LoomCore

extension LoomTheme {
    static func mixedHSB(_ from: [Double], _ to: [Double], _ fraction: Double) -> CGColor? {
        guard let space = genericRGB else { return nil }
        return CGColor(colorSpace: space, components: ColorRef.mixedHSBComponents(from, to, fraction).map { CGFloat($0) })
    }

    static func srgbComponents(_ c: CGColor) -> [Double]? {
        guard let converted = c.converted(to: LoomRasterSpace.sRGB, intent: .defaultIntent, options: nil),
              let parts = converted.components, parts.count == 4 else { return nil }
        return parts.map { Double($0) }
    }

    struct MixKey: Hashable {
        let from: CGColor
        let to: CGColor
        let fraction: CGFloat
    }

    static var mixes: [MixKey: CGColor] = [:]

    static func mixed(_ from: CGColor, _ to: CGColor, _ fraction: CGFloat) -> CGColor? {
        let key = MixKey(from: from, to: to, fraction: fraction)
        if let known = mixes[key] { return known }
        guard let blendSpace = genericRGB, let outputSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let a = from.converted(to: blendSpace, intent: .defaultIntent, options: nil),
              let b = to.converted(to: blendSpace, intent: .defaultIntent, options: nil),
              let x = a.components, let y = b.components, x.count == 4, y.count == 4,
              let blended = CGColor(colorSpace: blendSpace, components: (0..<4).map { x[$0] + (y[$0] - x[$0]) * fraction }),
              let made = blended.converted(to: outputSpace, intent: .defaultIntent, options: nil) else { return nil }
        if mixes.count > 64 { mixes.removeAll() }
        mixes[key] = made
        return made
    }
}
