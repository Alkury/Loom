import Foundation

enum LoomFontFallback {
    static func monospaced<Face>(
        bold: Bool,
        named: (String) -> Face?,
        fixedPitch: @autoclosure () -> Face?,
        system: @autoclosure () -> Face
    ) -> Face {
        named(bold ? "Menlo-Bold" : "Menlo-Regular") ?? fixedPitch() ?? system()
    }
}

final class LoomSlantedFaces {
    static let shared = LoomSlantedFaces()
    static let limit = 64

    private let lock = NSLock()
    private var faces: [ObjectIdentifier: (upright: LoomFont, slanted: LoomFont)] = [:]

    func slanted(_ font: LoomFont, make: () -> LoomFont) -> LoomFont {
        let key = ObjectIdentifier(font)
        lock.lock()
        let known = faces[key]?.slanted
        lock.unlock()
        if let known { return known }
        let made = make()
        lock.lock()
        defer { lock.unlock() }
        if faces.count >= Self.limit { faces.removeAll() }
        faces[key] = (font, made)
        return made
    }
}

final class LoomKeptFaces {
    static let monospaced = LoomKeptFaces()
    static let designed = LoomKeptFaces()
    static let limit = 64
    static let attempts = 10

    private let lock = NSLock()
    private var fonts: [String: LoomFont] = [:]

    func resolve(_ make: () -> LoomFont?) -> LoomFont? {
        for attempt in 0..<Self.attempts {
            guard let font = make() else { continue }
            let face = font.fontName
            guard !face.isEmpty else { continue }
            lock.lock()
            defer { lock.unlock() }
            if attempt > 0 || fonts[face] == nil {
                if fonts.count >= Self.limit { fonts.removeAll() }
                fonts[face] = font
            }
            return font
        }
        return nil
    }
}

#if !canImport(AppKit)
extension LoomSymbolAvailability {
    static let system: LoomSymbolCache? = nil
}

public struct LoomFontWeight: Hashable, Comparable {
    public let rawValue: CGFloat

    public init(rawValue: CGFloat) { self.rawValue = rawValue }

    public static let ultraLight = LoomFontWeight(rawValue: -0.8)
    public static let thin = LoomFontWeight(rawValue: -0.6)
    public static let light = LoomFontWeight(rawValue: -0.4)
    public static let regular = LoomFontWeight(rawValue: 0)
    public static let medium = LoomFontWeight(rawValue: 0.23)
    public static let semibold = LoomFontWeight(rawValue: 0.3)
    public static let bold = LoomFontWeight(rawValue: 0.4)
    public static let heavy = LoomFontWeight(rawValue: 0.56)
    public static let black = LoomFontWeight(rawValue: 0.62)

    public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

public struct LoomFontFace: Hashable {
    public var name: String?
    public var design: String?
    public var size: CGFloat
    public var weight: LoomFontWeight
    public var isItalic = false
    public var hasTabularDigits = false
    public var features: String?

    public init(name: String? = nil, design: String? = nil, size: CGFloat, weight: LoomFontWeight = .regular) {
        self.name = name
        self.design = design
        self.size = size
        self.weight = weight
    }
}

public enum LoomFontProvider {
    private static let lock = NSLock()
    private static var provider: ((LoomFontFace) -> LoomFont?)?

    public static func install(_ next: ((LoomFontFace) -> LoomFont?)?) {
        lock.withLock { provider = next }
    }

    static func font(_ face: LoomFontFace) -> LoomFont? {
        lock.withLock { provider }?(face).map { LoomFont($0, face: face) }
    }
}

public final class LoomFont: Hashable {
    public let fontName: String
    public let pointSize: CGFloat
    public let ascender: CGFloat
    public let descender: CGFloat
    public let leading: CGFloat
    public let capHeight: CGFloat
    public let isMonospaced: Bool
    public let face: LoomFontFace

    public convenience init(name: String, size: CGFloat, ascender: CGFloat, descender: CGFloat, leading: CGFloat = 0, capHeight: CGFloat) {
        self.init(name: name, size: size, ascender: ascender, descender: descender, leading: leading, capHeight: capHeight, isMonospaced: false)
    }

    public init(name: String, size: CGFloat, ascender: CGFloat, descender: CGFloat, leading: CGFloat = 0, capHeight: CGFloat, isMonospaced: Bool) {
        fontName = name
        pointSize = size
        self.ascender = ascender
        self.descender = descender
        self.leading = leading
        self.capHeight = capHeight
        self.isMonospaced = isMonospaced
        face = LoomFontFace(name: name, size: size)
    }

    init(_ font: LoomFont, face: LoomFontFace) {
        fontName = font.fontName
        pointSize = face.size
        ascender = font.ascender
        descender = font.descender
        leading = font.leading
        capHeight = font.capHeight
        isMonospaced = font.isMonospaced
        self.face = face
    }

    private convenience init(system face: LoomFontFace) {
        let isMonospaced = face.design == "monospaced"
        self.init(LoomFont(name: isMonospaced ? "system-monospaced" : "system", size: face.size, ascender: face.size * 0.966796875, descender: face.size * -0.2109375,
                           capHeight: face.size * 0.70458984375, isMonospaced: isMonospaced), face: face)
    }

    public static func make(_ face: LoomFontFace) -> LoomFont { LoomFontProvider.font(face) ?? LoomFont(system: face) }

    public static var systemFontSize: CGFloat { 13 }
    public static func systemFont(ofSize size: CGFloat, weight: LoomFontWeight = .regular) -> LoomFont { make(LoomFontFace(size: size, weight: weight)) }
    public static func boldSystemFont(ofSize size: CGFloat) -> LoomFont { systemFont(ofSize: size, weight: .bold) }
    public static func monospacedSystemFont(ofSize size: CGFloat, weight: LoomFontWeight) -> LoomFont { make(LoomFontFace(design: "monospaced", size: size, weight: weight)) }
    public static func loomMonospaced(ofSize size: CGFloat, weight: LoomFontWeight) -> LoomFont { monospacedSystemFont(ofSize: size, weight: weight) }
    public static func named(_ name: String, size: CGFloat) -> LoomFont? { LoomFontProvider.font(LoomFontFace(name: name, size: size)) }

    public static func monospacedDigitSystemFont(ofSize size: CGFloat, weight: LoomFontWeight) -> LoomFont {
        var face = LoomFontFace(size: size, weight: weight)
        face.hasTabularDigits = true
        return make(face)
    }

    public var isItalic: Bool { face.isItalic }
    public var isBold: Bool { face.weight >= .semibold }
    public var weight: LoomFontWeight { face.weight }

    public func italicized() -> LoomFont { changed { $0.isItalic = true } }

    public func designed(_ design: String, size: CGFloat) -> LoomFont {
        changed {
            $0.design = ["rounded", "serif"].contains(design) ? design : "monospaced"
            $0.size = size
        }
    }

    public func featured(_ features: String, size: CGFloat) -> LoomFont {
        changed {
            $0.features = [$0.features, features].compactMap { $0 }.joined(separator: ",")
            $0.size = size
        }
    }

    public func resized(_ size: CGFloat) -> LoomFont { changed { $0.size = size } }

    private func changed(_ change: (inout LoomFontFace) -> Void) -> LoomFont {
        var next = face
        change(&next)
        if let font = LoomFontProvider.font(next) { return font }
        guard next.name != nil else { return LoomFont(system: next) }
        let scale = pointSize > 0 ? next.size / pointSize : 1
        return LoomFont(LoomFont(name: fontName, size: next.size, ascender: ascender * scale, descender: descender * scale, leading: leading * scale,
                                 capHeight: capHeight * scale, isMonospaced: isMonospaced), face: next)
    }

    static var hasNativeBaselineReference: Bool { false }
    public var lineAscent: CGFloat { ascender }
    public var lineDescent: CGFloat { -descender }
    var baselineLineHeight: CGFloat { floor(ascender - descender) }
    var baselineCapHeight: CGFloat { capHeight }
    var baselineReferenceFont: LoomFont? { nil }

    public static func == (lhs: LoomFont, rhs: LoomFont) -> Bool {
        lhs.fontName == rhs.fontName && lhs.pointSize == rhs.pointSize && lhs.ascender == rhs.ascender && lhs.descender == rhs.descender
            && lhs.leading == rhs.leading && lhs.capHeight == rhs.capHeight && lhs.isMonospaced == rhs.isMonospaced && lhs.face == rhs.face
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(fontName)
        hasher.combine(pointSize)
        hasher.combine(isMonospaced)
    }
}
#endif
