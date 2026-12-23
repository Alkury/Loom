import LoomCore
import LoomGlassHosting

public struct LoomAppKitContext: LoomContextPlatform {
    public var makeNativeControl: LoomNativeControlFactory?
    public var previewNativeControl: LoomNativeControlPreview?
    public var makeGlass: LoomGlassFactory?
    public var makeGlassGroup: LoomGlassGroupFactory?
    public var textMenu: LoomTextMenuPresenter?

    public init() {}
}

public extension LoomUIContext {
    private var appKit: LoomAppKitContext {
        get { platform as? LoomAppKitContext ?? LoomAppKitContext() }
        set { platform = newValue }
    }

    var makeNativeControl: LoomNativeControlFactory? {
        get { appKit.makeNativeControl }
        set { appKit.makeNativeControl = newValue }
    }

    var previewNativeControl: LoomNativeControlPreview? {
        get { appKit.previewNativeControl }
        set { appKit.previewNativeControl = newValue }
    }

    var makeGlass: LoomGlassFactory? {
        get { appKit.makeGlass }
        set { appKit.makeGlass = newValue }
    }

    var makeGlassGroup: LoomGlassGroupFactory? {
        get { appKit.makeGlassGroup }
        set { appKit.makeGlassGroup = newValue }
    }

    var textMenu: LoomTextMenuPresenter? {
        get { appKit.textMenu }
        set { appKit.textMenu = newValue }
    }

    init(theme: LoomTheme, localize: @escaping (String) -> String, nativeControls: Set<NodeKind> = [], makeNativeControl: LoomNativeControlFactory?, measureNativeControl: LoomNativeControlMeasure? = nil) {
        self.init(theme: theme, localize: localize, nativeControls: nativeControls, measureNativeControl: measureNativeControl)
        self.makeNativeControl = makeNativeControl
    }
}

extension LoomTheme {
    var iconSet: LoomIconSet? { icons as? LoomIconSet }
}

extension TextSystem: LoomContextTextSystem {}

extension ContextEnvironment: LoomTextFontProvider, LoomSpanTextLayout {
    func loomTextFont(style: String, weight: String?, size: CGFloat?) -> LoomFont? {
        theme.font(FontSpec(style: style, size: size, weight: weight))
    }
    func loomSpanTextSize(_ spans: Value, style: Style, maxWidth: CGFloat, lineLimit: Int?) -> (size: CGSize, lines: Int)? {
        if let textSystem = textSystem as? TextSystem {
            detachedTextSystem = nil
            return textSystem.spanSize(spans, style: style, maxWidth: maxWidth, lineLimit: lineLimit)
        }
        let detached = detachedTextSystem as? TextSystem ?? TextSystem(theme: theme, hostTextRegistry: nil)
        detachedTextSystem = detached
        return detached.spanSize(spans, style: style, maxWidth: maxWidth, lineLimit: lineLimit)
    }
}
