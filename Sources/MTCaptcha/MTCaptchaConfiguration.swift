import CoreGraphics
import Foundation

/// Configuration for the MTCaptcha iOS widget.
///
/// Props mirror the web/Svelte MTCaptcha plugin where applicable.
/// `domainName` is iOS-specific (WebView base URL / allowed origin).
///
/// To expose a new field to the JS widget, also register it in
/// `MTCaptchaPropRegistry.clientConfigProps` — the HTML config is built from that list.
public struct MTCaptchaConfiguration: Equatable {
    /// Site key from the MTCaptcha Admin Console. Maps to `sitekey`.
    public var siteKey: String

    /// Fully qualified domain configured for the site in the Admin Console.
    /// Used as the WebView base URL so MTCaptcha can validate the origin.
    /// Example: `https://www.example.com`
    public var domainName: String

    /// DOM id used for explicit render. A stable id is generated when omitted.
    public var elementID: String?

    /// Extra class names on the anchor. The anchor always includes `mtcaptcha`.
    public var elementClassName: String?

    /// Test key from the Admin Console (next to the private key).
    public var enableTestMode: String?

    /// Active language code, for example `en`, `fr`, or `ta`.
    public var lang: String?

    /// JSON object string for label overrides keyed by language code (`customLangText`).
    public var customLangTextJSON: String?

    /// JSON object string for screen-reader labels keyed by language (`customAccessibilityText`).
    public var customAccessibilityTextJSON: String?

    /// JSON object string for font stack and font files (`customFonts`).
    public var customFontsJSON: String?

    /// JSON object string for color, font, and border overrides (`customStyle`).
    public var customStyleJSON: String?

    /// Preset widget theme. Defaults to `basic` when omitted in HTML output.
    /// Accepts: basic, overcast, neowhite, goldbezel, blackmoon, darkruby,
    /// touchoforange, caribbean, woodyallen, chrome, highcontrast.
    public var theme: String?

    /// Challenge mode. Use `imageonly` to force image challenges, or `standard`.
    public var challengeType: String?

    /// Action tag stored with the token (1-30 characters: letters, numbers, `-_. ,`).
    public var action: String?

    /// Widget size: `mini` or `standard`.
    public var widgetSize: String?

    /// Mini widget width, from 265 to 600.
    public var miniFormWidth: Double?

    /// Mini widget height, from 42 to 55.
    public var miniFormHeight: Double?

    /// Set to `false` to disable the loading animation. Defaults to `true`.
    public var loadAnimation: Bool?

    /// When `true`, outer text fades on its own.
    public var autoFadeOuterText: Bool?

    /// Visibility override when low-friction invisible mode is enabled:
    /// `force-visible` or `force-invisible`. Defaults to `force-visible` on iOS.
    public var lowFrictionInvisible: String?

    /// Ask MTCaptcha to block form submit until the captcha is complete.
    public var autoFormValidate: Bool?

    /// Preferred WebView height. Defaults adapt to `widgetSize` / `miniFormHeight`.
    public var preferredHeight: CGFloat?

    public init(
        siteKey: String,
        domainName: String,
        elementID: String? = nil,
        elementClassName: String? = nil,
        enableTestMode: String? = nil,
        lang: String? = nil,
        customLangTextJSON: String? = nil,
        customAccessibilityTextJSON: String? = nil,
        customFontsJSON: String? = nil,
        customStyleJSON: String? = nil,
        theme: String? = nil,
        challengeType: String? = nil,
        action: String? = nil,
        widgetSize: String? = nil,
        miniFormWidth: Double? = nil,
        miniFormHeight: Double? = nil,
        loadAnimation: Bool? = nil,
        autoFadeOuterText: Bool? = nil,
        lowFrictionInvisible: String? = nil,
        autoFormValidate: Bool? = nil,
        preferredHeight: CGFloat? = nil
    ) {
        self.siteKey = siteKey
        self.domainName = domainName
        self.elementID = elementID
        self.elementClassName = elementClassName
        self.enableTestMode = enableTestMode
        self.lang = lang
        self.customLangTextJSON = customLangTextJSON
        self.customAccessibilityTextJSON = customAccessibilityTextJSON
        self.customFontsJSON = customFontsJSON
        self.customStyleJSON = customStyleJSON
        self.theme = theme
        self.challengeType = challengeType
        self.action = action
        self.widgetSize = widgetSize
        self.miniFormWidth = miniFormWidth
        self.miniFormHeight = miniFormHeight
        self.loadAnimation = loadAnimation
        self.autoFadeOuterText = autoFadeOuterText
        self.lowFrictionInvisible = lowFrictionInvisible
        self.autoFormValidate = autoFormValidate
        self.preferredHeight = preferredHeight
    }

    /// Resolved height used by the widget container.
    public var resolvedHeight: CGFloat {
        if let preferredHeight {
            return preferredHeight
        }
        if widgetSize == "mini" {
            if let miniFormHeight {
                return CGFloat(miniFormHeight)
            }
            return 55
        }
        return 280
    }
}
