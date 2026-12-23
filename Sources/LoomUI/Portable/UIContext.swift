import Foundation
import LoomCore
import LoomGeometry

public typealias LoomTextCopier = (String) -> Bool
public typealias LoomAttributedTextCopier = (NSAttributedString) -> Bool
public typealias LoomNativeControlMeasure = (_ element: Element, _ maxWidth: CGFloat) -> CGSize?

public protocol LoomContextPlatform {}

public struct LoomUIContext {
    #if DEBUG
    public struct LiveAppearance {
        let theme: (LoomTheme) -> LoomTheme
        let observe: (@escaping () -> Void) -> LoomLiveRevisions.Subscription

        public init(theme: @escaping (LoomTheme) -> LoomTheme,
                    observe: @escaping (@escaping () -> Void) -> LoomLiveRevisions.Subscription) {
            self.theme = theme
            self.observe = observe
        }
    }

    public var liveAppearance: LiveAppearance?
    #endif
    public var theme: LoomTheme
    public var localize: (String) -> String
    public var locale: Locale?
    public var timeZone: TimeZone?
    public var nativeControls: Set<NodeKind>
    public var measureNativeControl: LoomNativeControlMeasure?
    public var platform: LoomContextPlatform?
    public var usesFrameTimers = false
    public var maximumElements = LoomRuntimeLimits.elements
    public var virtualizesLists = true
    public var libraries: LoomLibraries = .standard
    public var format: ((String, [Value]) -> String?)?
    public var profiler: LoomProfiler?
    public var copyText: LoomTextCopier?
    public var copyAttributedText: LoomAttributedTextCopier?

    public func makeEnvironment() -> LoomEnvironment {
        ContextEnvironment(self)
    }

    public init(theme: LoomTheme, localize: @escaping (String) -> String, nativeControls: Set<NodeKind> = [], measureNativeControl: LoomNativeControlMeasure? = nil) {
        self.theme = theme
        self.localize = localize
        self.nativeControls = nativeControls
        self.measureNativeControl = measureNativeControl
    }
}

protocol LoomContextTextSystem: AnyObject {
    var theme: LoomTheme { get set }
}

final class ContextEnvironment: LoomEnvironment, LoomSeedObserver {
    var onSeed: ((Int) -> Void)?
    func seed(_ value: Int) { onSeed?(value) }
    var theme: LoomTheme {
        didSet { detachedTextSystem?.theme = theme }
    }
    weak var textSystem: LoomContextTextSystem?
    var detachedTextSystem: LoomContextTextSystem?
    let localize: (String) -> String
    let locale: Locale?
    let timeZone: TimeZone?
    var loomLocale: Locale { locale ?? LoomEnvironmentDefaults.locale }
    var loomTimeZone: TimeZone { timeZone ?? LoomEnvironmentDefaults.timeZone }
    let format: ((String, [Value]) -> String?)?
    init(_ context: LoomUIContext) {
        self.theme = context.theme
        self.localize = context.localize
        self.locale = context.locale
        self.timeZone = context.timeZone
        self.format = context.format
    }
    func localized(_ key: String) -> String { localize(key) }
    func formatted(_ key: String, _ args: [Value]) -> String? { format?(key, args) }
}
