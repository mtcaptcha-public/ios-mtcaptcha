<p align="left">
  <a href="https://www.mtcaptcha.com/">
    <img src="https://www.mtcaptcha.com/brand/logo.svg" alt="MTCaptcha" height="40" />
  </a>
</p>

# ios-mtcaptcha

Official iOS SDK for [MTCaptcha](https://www.mtcaptcha.com/). Embeds the MTCaptcha widget in a `WKWebView` for UIKit and SwiftUI apps, with verified / expired / error callbacks and server-side token verification on your backend.

A login demo lives in [mtcaptcha-ios-example](https://github.com/mtcaptcha-public/mtcaptcha-ios-example), next to this repository.

## Why MTCaptcha

- GDPR compliance
- Enterprise friendly
- Accessibility compliance
- Adaptive risk engine
- High availability around the world

Learn more at [mtcaptcha.com](https://www.mtcaptcha.com/). Integration details are in the [developer guide](https://docs.mtcaptcha.com/dev-guide-quickstart).

## Requirements

- iOS 13.0+
- Swift 5.9+
- Xcode 15+

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies…** and add:

```text
https://github.com/mtcaptcha-public/ios-mtcaptcha.git
```

Or in `Package.swift`:

```swift
.package(url: "https://github.com/mtcaptcha-public/ios-mtcaptcha.git", from: "1.0.0")
```

### CocoaPods

```ruby
pod 'MTCaptcha', '~> 1.0.0'
```

Create a site key in the [MTCaptcha Admin Console](https://admin.mtcaptcha.com/) and allow your app domain (the value you pass as `domainName`).

## Basic usage (SwiftUI)

```swift
import SwiftUI
import MTCaptcha

struct LoginView: View {
    @State private var captcha: MTCaptcha?
    @State private var token: String?

    private let configuration = MTCaptchaConfiguration(
        siteKey: "YOUR_SITE_KEY",
        domainName: "https://www.example.com",
        action: "login"
    )

    var body: some View {
        VStack(spacing: 16) {
            MTCaptchaView(
                configuration: configuration,
                captchaRef: $captcha,
                onVerified: { state in
                    token = state.verifiedToken
                },
                onExpired: { _ in
                    token = nil
                },
                onError: { state in
                    print(state.statusDesc)
                }
            )
            .frame(height: configuration.resolvedHeight)

            Button("Continue") {
                let verified = captcha?.getVerifiedToken() ?? token
                print("Token:", verified ?? "nil")
            }
            .disabled(token == nil)
        }
        .padding()
    }
}
```

## Basic usage (UIKit)

```swift
import UIKit
import MTCaptcha

let configuration = MTCaptchaConfiguration(
    siteKey: "YOUR_SITE_KEY",
    domainName: "https://www.example.com",
    action: "login"
)

let captcha = MTCaptcha(configuration: configuration)
captcha.onVerified = { state in
    print("Verified:", state.verifiedToken ?? "")
}
captcha.onExpired = { _ in
    print("Expired")
}
captcha.onError = { state in
    print("Error:", state.statusDesc)
}

let widget = captcha.widgetViewController()
addChild(widget)
view.addSubview(widget.view)
widget.view.translatesAutoresizingMaskIntoConstraints = false
NSLayoutConstraint.activate([
    widget.view.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
    widget.view.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
    widget.view.centerYAnchor.constraint(equalTo: view.centerYAnchor),
    widget.view.heightAnchor.constraint(equalToConstant: captcha.preferredHeight)
])
widget.didMove(toParent: self)
```

`MTCaptchaView` (SwiftUI) already calls `destroy()` in `dismantleUIViewController`. For UIKit, call `captcha.destroy()` in the host controller’s `deinit` or when the screen is dismissed.

## Configuration

Props are defined once in `MTCaptchaPropRegistry` and written into the JS `mtcaptchaConfig` automatically.

### Adding a new prop

1. Add the field on `MTCaptchaConfiguration`
2. Register it in `MTCaptchaPropRegistry.clientConfigProps` (one line)

Do **not** edit `MTCaptchaHTMLBuilder` for new props — it only reads the registry.

Generate the docs table anytime:

```swift
print(MTCaptchaPropRegistry.propsMarkdownTable())
```

`domainName`, `elementID`, `elementClassName`, and `preferredHeight` are iOS layout/WebView helpers (not all map to JS config keys).

`theme` accepts: `basic`, `overcast`, `neowhite`, `goldbezel`, `blackmoon`, `darkruby`, `touchoforange`, `caribbean`, `woodyallen`, `chrome`, `highcontrast`.

## Callbacks and methods

Callbacks are registered in `MTCaptchaPropRegistry.callbackBindings`.

| API | Maps to | Description |
| --- | --- | --- |
| `onJSLoaded` | `jsloaded-callback` | MTCaptcha script has loaded. |
| `onRendered` | `rendered-callback` | Widget was rendered. |
| `onVerified` | `verified-callback` | User verified. `state.verifiedToken` is set. |
| `onExpired` | `verifyexpired-callback` | Last verified token expired. |
| `onError` | `error-callback` | Widget, site key, or connection error. |
| `getVerifiedToken()` | — | Returns the current token, or `nil`. |
| `getStatus()` | — | Returns the latest captcha state. |
| `reset()` | — | Reloads the widget. |
| `destroy()` | — | Tears down the WebView and network monitor. Always call this when the screen goes away. |

## Server verification

Keep the private key on the server. Do not embed it in the iOS app.

Send `getVerifiedToken()` to your backend and validate with the CheckToken API:

[Validate Token (With Private Key)](https://docs.mtcaptcha.com/dev-guide-validate-token)

```text
https://service.mtcaptcha.com/mtcv1/api/checktoken?privatekey=YOUR_PRIVATE_KEY&token=VERIFIED_TOKEN
```

| Option | Description |
| --- | --- |
| `privatekey` | The shared PrivateKey secret between your server and MTCaptcha. Required. |
| `token` | The VerifiedToken string. Required. |
| `tokenExpireMiniSec` | Sets the minimum expiration time (TTL) in seconds for the Verified-Token. Integer, max 1200. |
| `tokenDuplicateCallMaxCount` | Sets the duplicate call threshold from the default of one CheckToken call per token. Integer, max 20. |

## Example

```bash
cd ../mtcaptcha-ios-example
open MTCaptchaExample.xcodeproj
```

Replace `YOUR_SITE_KEY` and `domainName` in the example, then run on a simulator or device.

## Next.js / React / Vue / Svelte

- Next.js: [`nextjs-mtcaptcha`](https://github.com/mtcaptcha-public/nextjs-mtcaptcha)
- React: [`react-mtcaptcha`](https://github.com/mtcaptcha-public/react-mtcaptcha)
- Vue: [`vue-mtcaptcha`](https://github.com/mtcaptcha-public/vue-mtcaptcha)
- Svelte: [`svelte-mtcaptcha`](https://github.com/mtcaptcha-public/svelte-mtcaptcha)
- React Native: [`react-native-mtcaptcha`](https://github.com/mtcaptcha-public/react-native-mtcaptcha)

## License

MIT. See [LICENSE](LICENSE).

## Support

Issues and feature requests: [GitHub issue tracker](https://github.com/mtcaptcha-public/ios-mtcaptcha/issues).
