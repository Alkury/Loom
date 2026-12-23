import Foundation
import LoomCore
@testable import LoomUI
import XCTest

final class PortableThemeTests: XCTestCase {
    private func parts(_ color: LoomColor?, file: StaticString = #filePath, line: UInt = #line) throws -> [Double] {
        try XCTUnwrap(LoomTheme.srgbComponents(try XCTUnwrap(color, file: file, line: line)), file: file, line: line)
    }

    private func assert(_ color: LoomColor?, _ expected: [Double], accuracy: Double = 0.002, file: StaticString = #filePath, line: UInt = #line) throws {
        let found = try parts(color, file: file, line: line)
        XCTAssertEqual(found.count, expected.count, file: file, line: line)
        for (a, b) in zip(found, expected) { XCTAssertEqual(a, b, accuracy: accuracy, "\(found)", file: file, line: line) }
    }

    func testAThemeIsBuiltChangedAndReadBack() throws {
        var theme = LoomTheme(colors: ["accent": LoomTheme.rgb(0x2481cc)], fontSizes: ["body": (13, "regular")], isDark: false)
        let first = theme.identity
        try assert(theme.color(.token("accent"), default: "text"), [0x24, 0x81, 0xcc].map { Double($0) / 255 } + [1])
        XCTAssertNil(theme.colorOrNil(.token("missing")))
        XCTAssertEqual(theme.color(.token("missing"), default: "accent"), theme.colors["accent"])

        theme.colors["accent"] = LoomTheme.rgb(0xff0000, 0.5)
        XCTAssertNotEqual(theme.identity, first)
        try assert(theme.colorOrNil(.token("accent")), [1, 0, 0, 0.5])
        theme.colors["accent"] = LoomTheme.rgb(0x2481cc)
        XCTAssertEqual(theme.identity, first)

        var dark = theme
        dark.isDark = true
        XCTAssertNotEqual(dark.identity, theme.identity)
        XCTAssertFalse(dark.samePalette(theme))
        let themed = ColorRef.themed(.rgba(0xffffffff), .rgba(0x000000ff))
        try assert(theme.colorOrNil(themed), [1, 1, 1, 1])
        try assert(dark.colorOrNil(themed), [0, 0, 0, 1])
    }

    func testDerivedColoursAreTheSameOnEveryPlatform() throws {
        let theme = LoomTheme.light
        try assert(theme.colorOrNil(.alpha(.token("accent"), 0.5)), [0x24, 0x81, 0xcc].map { Double($0) / 255 } + [0.5])
        try assert(theme.colorOrNil(.mix(.rgba(0xff0000ff), .rgba(0x0000ffff), 0.5)), ColorRef.mixedComponents([1, 0, 0, 1], [0, 0, 1, 1], 0.5))
        try assert(theme.colorOrNil(.mixColors(.rgba(0xff0000ff), .rgba(0x0000ffff), 0.5)), ColorRef.blendedComponents([1, 0, 0, 1], [0, 0, 1, 1], 0.5), accuracy: 0.01)
        try assert(theme.colorOrNil(.mixHSB(.rgba(0xff8000ff), .rgba(0x00ff80ff), 0.5)), ColorRef.blendedHSBComponents([1, 128.0 / 255, 0, 1], [0, 1, 128.0 / 255, 1], 0.5), accuracy: 0.01)

        let shaded = try parts(theme.colorOrNil(.shade(.rgba(0x4080c0ff), 0.5)))
        XCTAssertEqual(shaded[2], 0x60 / 255.0, accuracy: 0.02)
        XCTAssertLessThan(shaded[0], shaded[1])
        XCTAssertLessThan(shaded[1], shaded[2])

        var filtered = theme
        filtered.colorFilter = LoomColorFilter(saturation: 0)
        let gray = try parts(filtered.colorOrNil(.rgba(0xff0000ff)))
        XCTAssertEqual(gray[0], gray[1], accuracy: 0.001)
        XCTAssertEqual(gray[1], gray[2], accuracy: 0.001)
    }

    func testSystemColoursFollowTheAppearance() {
        for (theme, isDark) in [(LoomTheme.light, false), (LoomTheme.dark, true)] {
            XCTAssertEqual(theme.isDark, isDark)
            for name in ["systemBlue", "systemTeal", "systemOrange", "systemYellow", "text", "background", "accent"] {
                XCTAssertNotNil(theme.colors[name], name)
            }
        }
    }

    func testFontsFollowTheStylesOfTheTheme() {
        var theme = LoomTheme.light
        XCTAssertEqual(theme.font(FontSpec(style: "title")).pointSize, 20)
        theme.fontSizes["title"] = (24, "bold")
        let title = theme.font(FontSpec(style: "title"))
        XCTAssertEqual(title.pointSize, 24)
        XCTAssertTrue(title.isBold)
        XCTAssertEqual(theme.font(FontSpec(style: "title", size: 30)).pointSize, 30)
        XCTAssertTrue(theme.font(FontSpec(size: 13, monospaced: true)).isMonospaced)
        XCTAssertTrue(LoomFont.italic(.text).isItalic)
        XCTAssertGreaterThan(title.ascender, 0)
        XCTAssertLessThan(title.descender, 0)

        let native = LoomFont.semibold(20)
        theme.nativeFonts["title"] = native
        XCTAssertEqual(theme.font(FontSpec(style: "title")), native)
        XCTAssertFalse(theme.sameFonts(.light))
    }

    func testAStyleRecoloursAThemeOnce() throws {
        let style = LoomThemeStyle(colors: ["accent": LoomTheme.rgb(0x00ff00)], fontSizes: ["body": 17])
        var first = LoomTheme.light, second = LoomTheme.light
        style.apply(to: &first)
        style.apply(to: &second)
        XCTAssertEqual(style.computations, 1)
        XCTAssertEqual(first.identity, second.identity)
        XCTAssertNotEqual(first.identity, LoomTheme.light.identity)
        try assert(first.colorOrNil(.token("accent")), [0, 1, 0, 1])
        XCTAssertEqual(first.font(FontSpec(style: "body")).pointSize, 17)
    }

    func testDocumentTokensReplaceColours() throws {
        let meta = LoomRecord(["tokens": .record(["accent": .string("#ff0000")])])
        XCTAssertTrue(LoomTheme.usesDocumentTokens(meta))
        let theme = LoomTheme.light.applyingDocumentTokens(meta)
        try assert(theme.colorOrNil(.token("accent")), [1, 0, 0, 1])
        XCTAssertEqual(LoomTheme.light.applyingDocumentTokens(LoomRecord([:])).identity, LoomTheme.light.identity)
    }

    func testAContextCarriesTheThemeAndThePlatform() throws {
        struct Platform: LoomContextPlatform { let name: String }
        var context = LoomUIContext(theme: .dark, localize: { "[\($0)]" })
        context.locale = Locale(identifier: "de_DE")
        context.timeZone = TimeZone(secondsFromGMT: 3600)
        context.format = { key, values in "\(key):\(values.count)" }
        context.measureNativeControl = { _, width in CGSize(width: width, height: 20) }
        var copied: [String] = []
        context.copyText = { copied.append($0); return true }
        XCTAssertEqual(context.copyText?("text"), true)
        XCTAssertEqual(copied, ["text"])

        let environment = context.makeEnvironment()
        XCTAssertEqual(environment.localized("key"), "[key]")
        XCTAssertEqual(environment.formatted("key", [.int(1), .int(2)]), "key:2")
        XCTAssertEqual(environment.loomLocale.identifier, "de_DE")
        XCTAssertEqual(environment.loomTimeZone.secondsFromGMT(), 3600)

        var other = context
        other.platform = Platform(name: "gtk")
        other.theme = .light
        XCTAssertEqual((other.platform as? Platform)?.name, "gtk")
        XCTAssertNil(context.platform)
        XCTAssertTrue(context.theme.isDark)
    }

    #if !canImport(AppKit)
    func testFontsComeFromThePlatformWhenItHasThem() {
        defer { LoomFontProvider.install(nil) }
        var asked: [LoomFontFace] = []
        LoomFontProvider.install { face in
            asked.append(face)
            guard face.name != "Missing" else { return nil }
            return LoomFont(name: face.name ?? "Inter", size: face.size, ascender: face.size, descender: -face.size / 4, capHeight: face.size / 2)
        }
        let font = LoomTheme.light.font(FontSpec(style: "title", design: 2))
        XCTAssertEqual(font.fontName, "Inter")
        XCTAssertEqual(font.ascender, 20)
        XCTAssertEqual(asked.last?.design, "rounded")
        XCTAssertEqual(asked.last?.weight, .semibold)
        XCTAssertNil(LoomFont.named("Missing", size: 13))
        let family = LoomFontFamily(id: "own", postScriptName: "Own", styles: [(.regular, "Regular"), (.bold, "Bold")])
        XCTAssertEqual(family.font(15, weight: .bold).fontName, "Own-Bold")
        XCTAssertEqual(font.italicized(), font.italicized())
        XCTAssertNotEqual(font.italicized(), font)
        XCTAssertEqual(font.resized(40).ascender, 40)
    }
    #endif
}
