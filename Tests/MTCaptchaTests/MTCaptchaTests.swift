import XCTest
@testable import MTCaptcha

final class MTCaptchaTests: XCTestCase {
    func testConfigurationResolvedHeightStandard() {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com"
        )
        XCTAssertEqual(config.resolvedHeight, 280)
    }

    func testConfigurationResolvedHeightMini() {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            widgetSize: "mini"
        )
        XCTAssertEqual(config.resolvedHeight, 55)
    }

    func testConfigurationResolvedHeightMiniFormHeight() {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            widgetSize: "mini",
            miniFormHeight: 45
        )
        XCTAssertEqual(config.resolvedHeight, 45)
    }

    func testStateParsingFromDictionary() {
        let state = MTCaptchaState(dictionary: [
            "statusCode": 200,
            "verifiedToken": "token-123",
            "isVerified": true,
            "isVisible": true,
            "statusDesc": "ok",
            "domID": "mtcaptcha-1"
        ])

        XCTAssertEqual(state.statusCode, 200)
        XCTAssertEqual(state.verifiedToken, "token-123")
        XCTAssertTrue(state.isVerified)
        XCTAssertEqual(state.domID, "mtcaptcha-1")
    }

    func testHTMLIncludesSiteKeyAndCallbacks() throws {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            action: "login"
        )
        let html = try MTCaptchaHTMLBuilder.makeHTML(configuration: config)
        XCTAssertTrue(html.contains("MTPublic-DemoKey9M"))
        XCTAssertTrue(html.contains("\"action\": \"login\""))
        XCTAssertTrue(html.contains("verified-callback"))
        XCTAssertTrue(html.contains("jsloaded-callback"))
        XCTAssertTrue(html.contains("rendered-callback"))
        XCTAssertTrue(html.contains("\"theme\": \"basic\""))
        XCTAssertTrue(html.contains("\"loadAnimation\": true"))
        XCTAssertTrue(html.contains("\"lowFrictionInvisible\": \"force-visible\""))
        XCTAssertTrue(html.contains("service.mtcaptcha.com"))
        XCTAssertTrue(html.contains("service.onerror"))
        XCTAssertTrue(html.contains("service2.onerror"))
    }

    func testHTMLIncludesExtendedProps() throws {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            elementID: "login-captcha",
            elementClassName: "my-captcha",
            lang: "en",
            customLangTextJSON: "{\"en\":{\"inputPrompt\":\"Type here\"}}",
            customAccessibilityTextJSON: "{\"en\":{\"default\":{\"iframeTitle\":\"Captcha\"}}}",
            customFontsJSON: "{\"defaultFontFamily\":\"Arial\"}",
            customStyleJSON: "{\"cardColor\":\"#fff\"}",
            theme: "chrome",
            challengeType: "imageonly",
            action: "signup",
            widgetSize: "mini",
            miniFormWidth: 320,
            miniFormHeight: 48,
            loadAnimation: false,
            autoFadeOuterText: true,
            lowFrictionInvisible: "force-invisible",
            autoFormValidate: true
        )
        let html = try MTCaptchaHTMLBuilder.makeHTML(configuration: config)
        XCTAssertTrue(html.contains("id=\"login-captcha\""))
        XCTAssertTrue(html.contains("class=\"mtcaptcha my-captcha\""))
        XCTAssertTrue(html.contains("\"lang\": \"en\""))
        XCTAssertTrue(html.contains("\"theme\": \"chrome\""))
        XCTAssertTrue(html.contains("\"challengeType\": \"imageonly\""))
        XCTAssertTrue(html.contains("\"widgetSize\": \"mini\""))
        XCTAssertTrue(html.contains("\"miniFormWidth\": 320"))
        XCTAssertTrue(html.contains("\"miniFormHeight\": 48"))
        XCTAssertTrue(html.contains("\"loadAnimation\": false"))
        XCTAssertTrue(html.contains("\"autoFadeOuterText\": true"))
        XCTAssertTrue(html.contains("\"lowFrictionInvisible\": \"force-invisible\""))
        XCTAssertTrue(html.contains("\"autoFormValidate\": true"))
        XCTAssertTrue(html.contains("\"customLangText\":"))
        XCTAssertTrue(html.contains("\"customAccessibilityText\":"))
        XCTAssertTrue(html.contains("\"customFonts\":"))
        XCTAssertTrue(html.contains("\"customStyle\":"))
    }

    func testRegistryDrivesClientConfig() throws {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            action: "login"
        )
        let entries = try MTCaptchaPropRegistry.resolvedClientConfig(for: config)
        let keys = entries.map(\.key)

        XCTAssertTrue(keys.contains("sitekey"))
        XCTAssertTrue(keys.contains("theme"))
        XCTAssertTrue(keys.contains("loadAnimation"))
        XCTAssertTrue(keys.contains("lowFrictionInvisible"))
        XCTAssertTrue(keys.contains("action"))
        for callback in MTCaptchaPropRegistry.callbackBindings {
            XCTAssertTrue(keys.contains(callback.configKey))
        }

        let html = try MTCaptchaHTMLBuilder.makeHTML(configuration: config)
        for prop in MTCaptchaPropRegistry.clientConfigProps {
            if prop.resolve(config) != nil {
                XCTAssertTrue(html.contains("\"\(prop.configKey)\""), "Missing registry prop \(prop.configKey)")
            }
        }
    }

    func testPropsMarkdownTableIncludesRegistryProps() {
        let table = MTCaptchaPropRegistry.propsMarkdownTable()
        XCTAssertTrue(table.contains("`siteKey`"))
        for prop in MTCaptchaPropRegistry.clientConfigProps {
            XCTAssertTrue(table.contains("`\(prop.name)`"), "Docs missing \(prop.name)")
            XCTAssertTrue(table.contains("`\(prop.configKey)`"), "Docs missing \(prop.configKey)")
        }
    }

    func testJSONInjectionIsRejected() {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            customLangTextJSON: "{}; fetch('https://evil.example'); //"
        )
        XCTAssertThrowsError(try MTCaptchaHTMLBuilder.makeHTML(configuration: config))
    }

    func testMalformedJSONIsRejected() {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            customStyleJSON: "{\"cardColor\":}"
        )
        XCTAssertThrowsError(try MTCaptchaHTMLBuilder.makeHTML(configuration: config))
    }

    func testValidJSONIsReserialized() throws {
        let config = MTCaptchaConfiguration(
            siteKey: "MTPublic-DemoKey9M",
            domainName: "https://www.example.com",
            customStyleJSON: "{\"cardColor\":\"#fff\"}"
        )
        let html = try MTCaptchaHTMLBuilder.makeHTML(configuration: config)
        XCTAssertTrue(html.contains("\"customStyle\": {\"cardColor\":\"#fff\"}"))
        XCTAssertFalse(html.contains("fetch("))
    }
}
