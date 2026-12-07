import Foundation

/// Captcha lifecycle status mirrored from the MTCaptcha JavaScript widget.
public struct MTCaptchaState: Equatable {
    public var statusCode: Int
    public var verifiedToken: String?
    public var isVerified: Bool
    public var isVisible: Bool
    public var statusDesc: String
    public var domID: String?

    public init(
        statusCode: Int = 0,
        verifiedToken: String? = nil,
        isVerified: Bool = false,
        isVisible: Bool = true,
        statusDesc: String = "",
        domID: String? = nil
    ) {
        self.statusCode = statusCode
        self.verifiedToken = verifiedToken
        self.isVerified = isVerified
        self.isVisible = isVisible
        self.statusDesc = statusDesc
        self.domID = domID
    }

    init(dictionary: [String: Any]) {
        if let code = dictionary["statusCode"] as? Int {
            statusCode = code
        } else if let code = dictionary["statusCode"] as? NSNumber {
            statusCode = code.intValue
        } else {
            statusCode = 0
        }

        verifiedToken = dictionary["verifiedToken"] as? String
        isVerified = (dictionary["isVerified"] as? Bool)
            ?? ((dictionary["isVerified"] as? NSNumber)?.boolValue ?? false)
        isVisible = (dictionary["isVisible"] as? Bool)
            ?? ((dictionary["isVisible"] as? NSNumber)?.boolValue ?? true)
        statusDesc = (dictionary["statusDesc"] as? String) ?? ""
        domID = dictionary["domID"] as? String
    }
}

/// Events posted from the embedded MTCaptcha widget to native code.
public enum MTCaptchaEvent: Equatable {
    /// MTCaptcha script has loaded (`jsloaded-callback`).
    case jsLoaded(MTCaptchaState)
    /// Widget was rendered (`rendered-callback`).
    case rendered(MTCaptchaState)
    /// User verified (`verified-callback`).
    case verified(MTCaptchaState)
    /// Last verified token expired (`verifyexpired-callback`).
    case expired(MTCaptchaState)
    /// Widget, site key, or connection error (`error-callback`).
    case error(MTCaptchaState)
}
