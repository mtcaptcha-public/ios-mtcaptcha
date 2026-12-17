import Foundation

/// Serialized value for one entry in the JS `mtcaptchaConfig` object.
public enum MTCaptchaConfigValue: Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    /// Raw JSON object/array literal (not quoted).
    case json(String)
}

/// One optional/defaulted prop that maps a Swift configuration field → JS config key.
///
/// ## Adding a new prop
/// 1. Add the property to `MTCaptchaConfiguration`
/// 2. Add **one** entry in `MTCaptchaPropRegistry.clientConfigProps` below
///
/// The HTML builder reads only this registry — you do not edit `MTCaptchaHTMLBuilder` for new props.
public struct MTCaptchaClientConfigProp {
    public let name: String
    public let configKey: String
    public let typeDescription: String
    public let required: Bool
    public let defaultDescription: String
    public let description: String
    let resolve: (MTCaptchaConfiguration) -> MTCaptchaConfigValue?

    public init(
        name: String,
        configKey: String,
        typeDescription: String,
        required: Bool = false,
        defaultDescription: String = "—",
        description: String,
        resolve: @escaping (MTCaptchaConfiguration) -> MTCaptchaConfigValue?
    ) {
        self.name = name
        self.configKey = configKey
        self.typeDescription = typeDescription
        self.required = required
        self.defaultDescription = defaultDescription
        self.description = description
        self.resolve = resolve
    }

    /// Optional string prop. Empty / whitespace values are omitted.
    public static func string(
        _ name: String,
        configKey: String,
        keyPath: KeyPath<MTCaptchaConfiguration, String?>,
        default defaultValue: String? = nil,
        defaultDescription: String? = nil,
        description: String
    ) -> MTCaptchaClientConfigProp {
        MTCaptchaClientConfigProp(
            name: name,
            configKey: configKey,
            typeDescription: "String?",
            required: false,
            defaultDescription: defaultDescription ?? defaultValue.map { "`\($0)`" } ?? "—",
            description: description
        ) { config in
            let raw = config[keyPath: keyPath]?.trimmingCharacters(in: .whitespacesAndNewlines)
            if let raw, !raw.isEmpty {
                return .string(raw)
            }
            if let defaultValue {
                return .string(defaultValue)
            }
            return nil
        }
    }

    /// Optional number prop.
    public static func number(
        _ name: String,
        configKey: String,
        keyPath: KeyPath<MTCaptchaConfiguration, Double?>,
        defaultDescription: String = "—",
        description: String
    ) -> MTCaptchaClientConfigProp {
        MTCaptchaClientConfigProp(
            name: name,
            configKey: configKey,
            typeDescription: "Double?",
            required: false,
            defaultDescription: defaultDescription,
            description: description
        ) { config in
            guard let value = config[keyPath: keyPath] else { return nil }
            return .number(value)
        }
    }

    /// Optional bool prop, with optional default when unset.
    public static func bool(
        _ name: String,
        configKey: String,
        keyPath: KeyPath<MTCaptchaConfiguration, Bool?>,
        default defaultValue: Bool? = nil,
        defaultDescription: String? = nil,
        description: String
    ) -> MTCaptchaClientConfigProp {
        MTCaptchaClientConfigProp(
            name: name,
            configKey: configKey,
            typeDescription: "Bool?",
            required: false,
            defaultDescription: defaultDescription
                ?? defaultValue.map { $0 ? "`true`" : "`false`" }
                ?? "—",
            description: description
        ) { config in
            if let value = config[keyPath: keyPath] {
                return .bool(value)
            }
            if let defaultValue {
                return .bool(defaultValue)
            }
            return nil
        }
    }

    /// Optional JSON object string prop (`customStyle`, etc.).
    ///
    /// Values are parsed and re-serialized. Invalid JSON or trailing script is rejected by
    /// `MTCaptchaPropRegistry.resolvedClientConfig(for:)`.
    public static func json(
        _ name: String,
        configKey: String,
        keyPath: KeyPath<MTCaptchaConfiguration, String?>,
        description: String
    ) -> MTCaptchaClientConfigProp {
        MTCaptchaClientConfigProp(
            name: name,
            configKey: configKey,
            typeDescription: "String? (JSON)",
            required: false,
            defaultDescription: "—",
            description: description
        ) { config in
            guard let raw = config[keyPath: keyPath]?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !raw.isEmpty else {
                return nil
            }
            // Placeholder — sanitized in `resolvedClientConfig(for:)`.
            return .json(raw)
        }
    }
}

/// Fixed callback wiring from native bridge → MTCaptcha JS config keys.
public struct MTCaptchaCallbackBinding: Equatable {
    public let name: String
    public let configKey: String
    public let jsFunctionName: String
    public let eventName: String
    public let description: String
}

/// Single source of truth for widget props and callbacks.
///
/// HTML `mtcaptchaConfig` is generated from `clientConfigProps` + `callbackBindings`.
public enum MTCaptchaPropRegistry {
    /// Required `sitekey` is always emitted from `configuration.siteKey`.
    public static let siteKeyConfigKey = "sitekey"

    /// Optional/defaulted props. Add new widget props here.
    public static let clientConfigProps: [MTCaptchaClientConfigProp] = [
        .string(
            "enableTestMode",
            configKey: "enableTestMode",
            keyPath: \.enableTestMode,
            description: "Test key from the Admin Console, next to the private key."
        ),
        .string(
            "lang",
            configKey: "lang",
            keyPath: \.lang,
            description: "Active language code, for example en, fr, or ta."
        ),
        .json(
            "customLangTextJSON",
            configKey: "customLangText",
            keyPath: \.customLangTextJSON,
            description: "Label overrides keyed by language code."
        ),
        .json(
            "customAccessibilityTextJSON",
            configKey: "customAccessibilityText",
            keyPath: \.customAccessibilityTextJSON,
            description: "Screen-reader labels keyed by language, then by default or a widget state."
        ),
        .json(
            "customFontsJSON",
            configKey: "customFonts",
            keyPath: \.customFontsJSON,
            description: "Default font family and custom font files for the widget."
        ),
        .json(
            "customStyleJSON",
            configKey: "customStyle",
            keyPath: \.customStyleJSON,
            description: "Color, font, and border overrides."
        ),
        .string(
            "theme",
            configKey: "theme",
            keyPath: \.theme,
            default: "basic",
            description: "Preset widget theme."
        ),
        .string(
            "challengeType",
            configKey: "challengeType",
            keyPath: \.challengeType,
            description: "Use imageonly to force image challenges, or standard."
        ),
        .string(
            "action",
            configKey: "action",
            keyPath: \.action,
            description: "Action tag. Must match ^[a-zA-Z0-9\\-_. ,]{1,30}$."
        ),
        .string(
            "widgetSize",
            configKey: "widgetSize",
            keyPath: \.widgetSize,
            description: "Widget size: mini or standard."
        ),
        .number(
            "miniFormWidth",
            configKey: "miniFormWidth",
            keyPath: \.miniFormWidth,
            defaultDescription: "responsive",
            description: "Mini widget width, from 265 to 600."
        ),
        .number(
            "miniFormHeight",
            configKey: "miniFormHeight",
            keyPath: \.miniFormHeight,
            defaultDescription: "`45`",
            description: "Mini widget height, from 42 to 55."
        ),
        .bool(
            "loadAnimation",
            configKey: "loadAnimation",
            keyPath: \.loadAnimation,
            default: true,
            description: "Set to false to disable the loading animation."
        ),
        .bool(
            "autoFadeOuterText",
            configKey: "autoFadeOuterText",
            keyPath: \.autoFadeOuterText,
            description: "When true, outer text fades on its own."
        ),
        .string(
            "lowFrictionInvisible",
            configKey: "lowFrictionInvisible",
            keyPath: \.lowFrictionInvisible,
            default: "force-visible",
            description: "Visibility override: force-visible or force-invisible."
        ),
        .bool(
            "autoFormValidate",
            configKey: "autoFormValidate",
            keyPath: \.autoFormValidate,
            description: "Blocks HTML form submit until the captcha is complete."
        )
    ]

    /// Native bridge callbacks always wired into the widget.
    public static let callbackBindings: [MTCaptchaCallbackBinding] = [
        .init(
            name: "onJSLoaded",
            configKey: "jsloaded-callback",
            jsFunctionName: "mt_jsloadedcb",
            eventName: "jsloaded",
            description: "The MTCaptcha script has loaded."
        ),
        .init(
            name: "onRendered",
            configKey: "rendered-callback",
            jsFunctionName: "mt_renderedcb",
            eventName: "rendered",
            description: "The widget was rendered."
        ),
        .init(
            name: "onVerified",
            configKey: "verified-callback",
            jsFunctionName: "mt_verifiedcb",
            eventName: "verified",
            description: "The user is verified. state.verifiedToken is set."
        ),
        .init(
            name: "onExpired",
            configKey: "verifyexpired-callback",
            jsFunctionName: "mt_verifyexpiredcb",
            eventName: "expired",
            description: "The last verified token expired."
        ),
        .init(
            name: "onError",
            configKey: "error-callback",
            jsFunctionName: "mt_errorcb",
            eventName: "error",
            description: "A widget, site key, or connection error occurred."
        )
    ]

    /// Builds JS config entries for the given configuration from the registry.
    ///
    /// JSON string props are parsed and re-serialized. Throws if any JSON value is invalid.
    public static func resolvedClientConfig(
        for configuration: MTCaptchaConfiguration
    ) throws -> [(key: String, value: MTCaptchaConfigValue)] {
        var entries: [(String, MTCaptchaConfigValue)] = [
            (siteKeyConfigKey, .string(configuration.siteKey))
        ]

        for prop in clientConfigProps {
            guard let value = prop.resolve(configuration) else { continue }
            switch value {
            case .json(let raw):
                do {
                    let sanitized = try MTCaptchaJSON.sanitizedObjectOrArrayLiteral(raw)
                    entries.append((prop.configKey, .json(sanitized)))
                } catch {
                    throw MTCaptchaConfigurationError.invalidJSON("\(prop.name): \(error.localizedDescription)")
                }
            default:
                entries.append((prop.configKey, value))
            }
        }

        for callback in callbackBindings {
            entries.append((callback.configKey, .string(callback.jsFunctionName)))
        }

        return entries
    }

    /// Markdown table of registered props (useful for docs / ticket updates).
    public static func propsMarkdownTable() -> String {
        var rows = [
            "| Name | Config key | Type | Required | Default | Description |",
            "| --- | --- | --- | --- | --- | --- |",
            "| `siteKey` | `sitekey` | `String` | Yes | — | Site key from the MTCaptcha Admin Console. |",
            "| `domainName` | — | `String` | Yes | — | WebView base URL / allowed origin (iOS-only). |",
            "| `elementID` | DOM `id` | `String?` | No | — | DOM id on the captcha anchor. |",
            "| `elementClassName` | — | `String?` | No | — | Extra class names; anchor always includes `mtcaptcha`. |",
            "| `preferredHeight` | — | `CGFloat?` | No | from size | Native WebView container height override. |"
        ]

        for prop in clientConfigProps {
            rows.append(
                "| `\(prop.name)` | `\(prop.configKey)` | `\(prop.typeDescription)` | \(prop.required ? "Yes" : "No") | \(prop.defaultDescription) | \(prop.description) |"
            )
        }

        return rows.joined(separator: "\n")
    }
}
