import Network
import UIKit
import WebKit

/// UIKit view controller that hosts the MTCaptcha widget inside a `WKWebView`.
public final class MTCaptchaWidgetViewController: UIViewController, WKScriptMessageHandler, WKNavigationDelegate {
    public var onEvent: ((MTCaptchaEvent) -> Void)?

    private let configuration: MTCaptchaConfiguration
    private var webView: WKWebView!
    private var destroyed = false
    private var networkErrorReported = false
    private var loadFailed = false
    private var primaryScriptFailed = false
    private var backupScriptFailed = false
    private var hasPathUpdate = false
    private var pathSatisfied = true
    private let pathMonitor = NWPathMonitor()
    private let pathMonitorQueue = DispatchQueue(label: "com.mtcaptcha.pathMonitor")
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
        do {
            let webView = try makeWebView()
            self.webView = webView
            view = webView
        } catch {
            view = UIView()
            DispatchQueue.main.async { [weak self] in
                self?.reportError(
                    MTCaptchaState(
                        statusCode: Self.errorWebViewUnavailable,
                        isVerified: false,
                        statusDesc: "WebView unavailable: \(error.localizedDescription)"
                    )
                )
            }
        }
    }

    public override func viewDidLoad() {
        super.viewDidLoad()
        startNetworkMonitor()
        if webView != nil {
            loadWidget()
        }
    }

    deinit {
        destroy()
    }

    /// Reloads the widget HTML and clears the current token.
    public func reset() {
        guard !destroyed else { return }
        verifiedToken = nil
        lastState = MTCaptchaState()
        networkErrorReported = false
        loadFailed = false
        primaryScriptFailed = false
        backupScriptFailed = false
        loadWidget()
    }

    /// Tears down the WebView, network monitor, and message handlers.
    public func destroy() {
        guard !destroyed else { return }
        destroyed = true
        onEvent = nil
        stopNetworkMonitor()
        tearDownWebView()
    }

    /// Returns the current verified token, or `nil` when the user is not verified.
    public func getVerifiedToken() -> String? {
        verifiedToken
    }

    private func makeWebView() throws -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(WeakScriptMessageHandler(delegate: self), name: Self.bridgeName)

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
        return webView
    }

    private func loadWidget() {
        guard !destroyed, let webView else { return }
        if !isNetworkAvailable() {
            reportNetworkError()
            return
        }

        networkErrorReported = false
        loadFailed = false
        primaryScriptFailed = false
        backupScriptFailed = false

        let html: String
        do {
            html = try MTCaptchaHTMLBuilder.makeHTML(configuration: configuration)
        } catch {
            reportError(
                MTCaptchaState(
                    statusCode: Self.errorInvalidConfig,
                    isVerified: false,
                    statusDesc: error.localizedDescription
                )
            )
            return
        }

        let baseURL = URL(string: configuration.domainName)
        webView.loadHTMLString(html, baseURL: baseURL)
    }

    private func tearDownWebView() {
        guard let webView else { return }
        webView.configuration.userContentController.removeScriptMessageHandler(forName: Self.bridgeName)
        webView.configuration.userContentController.removeAllUserScripts()
        webView.stopLoading()
        webView.navigationDelegate = nil
        webView.removeFromSuperview()
        self.webView = nil
    }

    private func recreateWebViewAfterCrash() {
        guard !destroyed else { return }
        tearDownWebView()
        do {
            let created = try makeWebView()
            webView = created
            view = created
            reportError(
                MTCaptchaState(
                    statusCode: Self.errorRenderProcessGone,
                    isVerified: false,
                    statusDesc: "WebView content process terminated"
                )
            )
            loadWidget()
        } catch {
            reportError(
                MTCaptchaState(
                    statusCode: Self.errorWebViewUnavailable,
                    isVerified: false,
                    statusDesc: "WebView unavailable: \(error.localizedDescription)"
                )
            )
        }
    }

    // MARK: - Network

    private func startNetworkMonitor() {
        pathMonitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                guard let self, !self.destroyed else { return }
                self.hasPathUpdate = true
                self.pathSatisfied = path.status == .satisfied
                if self.pathSatisfied {
                    if self.loadFailed || self.networkErrorReported {
                        self.networkErrorReported = false
                        self.loadWidget()
                    }
                } else {
                    self.reportNetworkError()
                }
            }
        }
        pathMonitor.start(queue: pathMonitorQueue)
    }

    private func stopNetworkMonitor() {
        pathMonitor.cancel()
        pathMonitor.pathUpdateHandler = nil
    }

    private func isNetworkAvailable() -> Bool {
        // Until the first NWPathMonitor callback, allow the initial load attempt.
        if !hasPathUpdate {
            return true
        }
        return pathSatisfied
    }

    private func reportNetworkError() {
        guard !destroyed, !networkErrorReported else { return }
        networkErrorReported = true
        loadFailed = true
        verifiedToken = nil
        let state = MTCaptchaState(
            statusCode: Self.errorNetwork,
            isVerified: false,
            statusDesc: Self.connectionErrorMessage
        )
        lastState = state
        onEvent?(.error(state))
    }

    private func reportError(_ state: MTCaptchaState) {
        guard !destroyed else { return }
        if state.isVerified {
            verifiedToken = state.verifiedToken
        } else {
            verifiedToken = nil
        }
        lastState = state
        onEvent?(.error(state))
    }

    // MARK: - WKScriptMessageHandler

    public func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard !destroyed else { return }
        guard message.name == Self.bridgeName else { return }
        guard isAllowedMessageOrigin(message.frameInfo.securityOrigin) else { return }
        guard let body = message.body as? [String: Any],
              let eventName = body["event"] as? String,
              Self.allowedEvents.contains(eventName) else {
            return
        }
        if body["status"] != nil, !(body["status"] is [String: Any]) {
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
            if !isNetworkAvailable() {
                reportNetworkError()
            } else {
                reportError(state)
            }
        case "scriptError":
            handleScriptError(state.statusDesc)
        default:
            break
        }
    }

    private func handleScriptError(_ which: String) {
        let normalized = which.lowercased()
        if normalized.contains("primary") {
            primaryScriptFailed = true
        } else if normalized.contains("backup") {
            backupScriptFailed = true
        }
        if primaryScriptFailed && backupScriptFailed {
            reportNetworkError()
        }
    }

    private func isAllowedMessageOrigin(_ origin: WKSecurityOrigin) -> Bool {
        let scheme = origin.`protocol`.lowercased()
        guard scheme == "http" || scheme == "https" else { return false }
        let host = origin.host.lowercased()
        if isMtcaptchaHost(host) {
            return true
        }
        guard let allowedHost = URL(string: configuration.domainName)?.host?.lowercased() else {
            return false
        }
        return host == allowedHost
    }

    private func isMtcaptchaHost(_ host: String) -> Bool {
        host == "mtcaptcha.com" || host.hasSuffix(".mtcaptcha.com")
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
            openExternalURL(url)
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    public func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        handleMainFrameNavigationFailure(error)
    }

    public func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        handleMainFrameNavigationFailure(error)
    }

    public func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        DispatchQueue.main.async { [weak self] in
            self?.recreateWebViewAfterCrash()
        }
    }

    private func handleMainFrameNavigationFailure(_ error: Error) {
        let nsError = error as NSError
        // Ignore cancellations from our own link handling / reloads.
        if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled {
            return
        }
        reportNetworkError()
    }

    private func openExternalURL(_ url: URL) {
        guard UIApplication.shared.canOpenURL(url) else { return }
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
    }

    private static let bridgeName = "mtcaptcha"
    private static let allowedEvents: Set<String> = [
        "jsloaded", "rendered", "verified", "expired", "error", "scriptError"
    ]

    static let connectionErrorMessage =
        "Failed to reach web service, Please check your internet connection and try again"
    static let errorNetwork = -100
    static let errorInvalidConfig = -101
    static let errorRenderProcessGone = -102
    static let errorWebViewUnavailable = -103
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
