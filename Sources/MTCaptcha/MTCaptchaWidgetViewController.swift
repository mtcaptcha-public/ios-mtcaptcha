import UIKit
import WebKit

/// UIKit view controller that hosts the MTCaptcha widget inside a `WKWebView`.
public final class MTCaptchaWidgetViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    public var onEvent: ((MTCaptchaEvent) -> Void)?

    private let configuration: MTCaptchaConfiguration
    private var webView: WKWebView!
    private(set) var verifiedToken: String?
    private(set) var lastState: MTCaptchaState = MTCaptchaState()

    public init(configuration: MTCaptchaConfiguration) {
        self.configuration = configuration
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func loadView() {
        let contentController = WKUserContentController()
        contentController.add(WeakScriptMessageHandler(delegate: self), name: "mtcaptcha")

        let webConfiguration = WKWebViewConfiguration()
        webConfiguration.userContentController = contentController
        if #available(iOS 14.0, *) {
            webConfiguration.defaultWebpagePreferences.allowsContentJavaScript = true
        }

        let webView = WKWebView(frame: .zero, configuration: webConfiguration)
        webView.navigationDelegate = self
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        self.webView = webView
        view = webView
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        loadWidget()
    }

    deinit {
        destroy()
    }

    /// Reloads the widget HTML and clears the current token.
    public func reset() {
        verifiedToken = nil
        lastState = MTCaptchaState()
        loadWidget()
    }

    /// Tears down the WebView and message handlers.
    public func destroy() {
        guard let webView else { return }
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "mtcaptcha")
        webView.configuration.userContentController.removeAllUserScripts()
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.removeFromSuperview()
        self.webView = nil
    }

    /// Returns the current verified token, or `nil` when the user is not verified.
    public func getVerifiedToken() -> String? {
        verifiedToken
    }

    private func loadWidget() {
        let html = MTCaptchaHTMLBuilder.makeHTML(configuration: configuration)
        let baseURL = URL(string: configuration.domainName)
        webView.loadHTMLString(html, baseURL: baseURL)
    }

    // MARK: - WKScriptMessageHandler

    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "mtcaptcha",
              let body = message.body as? [String: Any],
              let eventName = body["event"] as? String else {
            return
        }

        let statusDictionary = (body["status"] as? [String: Any]) ?? [:]
        let state = MTCaptchaState(dictionary: statusDictionary)
        lastState = state

        switch eventName {
        case "jsloaded":
            onEvent?(.jsLoaded(state))
        case "rendered":
            onEvent?(.rendered(state))
        case "verified":
            verifiedToken = state.verifiedToken
            onEvent?(.verified(state))
        case "expired":
            verifiedToken = nil
            onEvent?(.expired(state))
        case "error":
            onEvent?(.error(state))
        default:
            break
        }
    }

    // MARK: - WKNavigationDelegate

    public func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if navigationAction.navigationType == .linkActivated,
           let url = navigationAction.request.url,
           let scheme = url.scheme?.lowercased(),
           scheme == "http" || scheme == "https" {
            UIApplication.shared.open(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
}

/// Avoids a retain cycle between `WKUserContentController` and the view controller.
private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    weak var delegate: WKScriptMessageHandler?

    init(delegate: WKScriptMessageHandler) {
        self.delegate = delegate
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        delegate?.userContentController(userContentController, didReceive: message)
    }
}
