import Foundation
import LoomCore

enum LoomHostFonts {
    private static let lock = NSLock()
    private static var provider: ((CGFloat, LoomFontWeight) -> LoomFont)?

    static func use(_ next: ((CGFloat, LoomFontWeight) -> LoomFont)?) {
        lock.withLock { provider = next }
    }

    static func font(size: CGFloat, weight: LoomFontWeight) -> LoomFont? {
        lock.withLock { provider }?(size, weight)
    }
}
