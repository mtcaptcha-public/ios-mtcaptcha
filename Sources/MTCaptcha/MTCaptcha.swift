import UIKit

/// Main entry point for the MTCaptcha iOS SDK.
///
/// Each instance manages a `UIViewController` that renders the MTCaptcha widget
/// inside a `WKWebView`, similar to how web and React Native integrations embed the script.
@objc
public final class MTCaptcha: NSObject {
    public static let version = "1.0.0"

    private let configuration: MTCaptchaConfiguration
    private let viewController: MTCaptchaWidgetViewController

    /// Called when the MTCaptcha JavaScript library has loaded (`jsloaded-callback`).
    public var onJSLoaded: ((MTCaptchaState) -> Void)?
    /// Called when the widget is rendered (`rendered-callback`).
    public var onRendered: ((MTCaptchaState) -> Void)?
    /// Called when the user is verified (`verified-callback`).
    public var onVerified: ((MTCaptchaState) -> Void)?
    /// Called when the last verified token expires (`verifyexpired-callback`).
    public var onExpired: ((MTCaptchaState) -> Void)?
    /// Called for widget or connection errors (`error-callback`).
    public var onError: ((MTCaptchaState) -> Void)?

    /// Creates an MTCaptcha controller with the given configuration.
    public init(configuration: MTCaptchaConfiguration) {
        self.configuration = configuration
        self.viewController = MTCaptchaWidgetViewController(configuration: configuration)
        super.init()
        bindEvents()
    }

    /// Convenience initializer with the required keys.
    public convenience init(siteKey: String, domainName: String) {
        self.init(configuration: MTCaptchaConfiguration(siteKey: siteKey, domainName: domainName))
    }

    /// View controller that hosts the captcha widget. Add it to your view hierarchy.
    public func widgetViewController() -> MTCaptchaWidgetViewController {
        viewController
    }

    /// Preferred height for laying out the widget container.
    public var preferredHeight: CGFloat {
        configuration.resolvedHeight
    }

    /// Current verified token, or `nil` when not verified.
    public func getVerifiedToken() -> String? {
        viewController.getVerifiedToken()
    }

    /// Latest captcha state received from the widget.
    public func getStatus() -> MTCaptchaState {
        viewController.lastState
    }

    /// Reloads the widget and clears the current token.
    public func reset() {
        viewController.reset()
    }

    /// Removes the widget and tears down the WebView.
    public func destroy() {
        viewController.destroy()
    }

    private func bindEvents() {
        viewController.onEvent = { [weak self] event in
            guard let self else { return }
            switch event {
            case .jsLoaded(let state):
                self.onJSLoaded?(state)
            case .rendered(let state):
                self.onRendered?(state)
            case .verified(let state):
                self.onVerified?(state)
            case .expired(let state):
                self.onExpired?(state)
            case .error(let state):
                self.onError?(state)
            }
        }
    }
}
