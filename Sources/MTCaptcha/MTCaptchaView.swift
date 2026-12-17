import SwiftUI

/// SwiftUI wrapper around the MTCaptcha UIKit widget.
public struct MTCaptchaView: UIViewControllerRepresentable {
    public var configuration: MTCaptchaConfiguration
    public var onJSLoaded: ((MTCaptchaState) -> Void)?
    public var onRendered: ((MTCaptchaState) -> Void)?
    public var onVerified: ((MTCaptchaState) -> Void)?
    public var onExpired: ((MTCaptchaState) -> Void)?
    public var onError: ((MTCaptchaState) -> Void)?
    public var captchaRef: Binding<MTCaptcha?>?

    public init(
        configuration: MTCaptchaConfiguration,
        captchaRef: Binding<MTCaptcha?>? = nil,
        onJSLoaded: ((MTCaptchaState) -> Void)? = nil,
        onRendered: ((MTCaptchaState) -> Void)? = nil,
        onVerified: ((MTCaptchaState) -> Void)? = nil,
        onExpired: ((MTCaptchaState) -> Void)? = nil,
        onError: ((MTCaptchaState) -> Void)? = nil
    ) {
        self.configuration = configuration
        self.captchaRef = captchaRef
        self.onJSLoaded = onJSLoaded
        self.onRendered = onRendered
        self.onVerified = onVerified
        self.onExpired = onExpired
        self.onError = onError
    }

    public func makeUIViewController(context: Context) -> MTCaptchaWidgetViewController {
        let captcha = MTCaptcha(configuration: configuration)
        captcha.onJSLoaded = onJSLoaded
        captcha.onRendered = onRendered
        captcha.onVerified = onVerified
        captcha.onExpired = onExpired
        captcha.onError = onError
        context.coordinator.captcha = captcha
        DispatchQueue.main.async {
            captchaRef?.wrappedValue = captcha
        }
        return captcha.widgetViewController()
    }

    public func updateUIViewController(_ uiViewController: MTCaptchaWidgetViewController, context: Context) {
        context.coordinator.captcha?.onJSLoaded = onJSLoaded
        context.coordinator.captcha?.onRendered = onRendered
        context.coordinator.captcha?.onVerified = onVerified
        context.coordinator.captcha?.onExpired = onExpired
        context.coordinator.captcha?.onError = onError
    }

    public static func dismantleUIViewController(
        _ uiViewController: MTCaptchaWidgetViewController,
        coordinator: Coordinator
    ) {
        coordinator.captcha?.destroy()
        coordinator.captcha = nil
    }

    public func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    public final class Coordinator {
        var captcha: MTCaptcha?
    }
}
