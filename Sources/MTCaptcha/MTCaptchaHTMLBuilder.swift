import Foundation

enum MTCaptchaHTMLBuilder {
    static func makeHTML(configuration: MTCaptchaConfiguration) throws -> String {
        let configBody = try MTCaptchaPropRegistry.resolvedClientConfig(for: configuration)
            .map { key, value in "\"\(escapeJS(key))\": \(serialize(value))" }
            .joined(separator: ",\n              ")

        let callbackFns = MTCaptchaPropRegistry.callbackBindings
            .map { binding in
                "function \(binding.jsFunctionName)(state) { send(\"\(escapeJS(binding.eventName))\", state); }"
            }
            .joined(separator: "\n            ")

        var classNames = ["mtcaptcha"]
        if let extra = nonEmpty(configuration.elementClassName) {
            classNames.append(extra)
        }
        let classAttr = classNames.joined(separator: " ")
        let idAttr: String
        if let elementID = nonEmpty(configuration.elementID) {
            idAttr = " id=\"\(escapeHTML(elementID))\""
        } else {
            idAttr = ""
        }

        return """
        <!DOCTYPE html>
        <html>
        <head>
          <meta charset="UTF-8">
          <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1"/>
          <style>
            html, body {
              margin: 0;
              padding: 0;
              width: 100%;
              background-color: transparent;
            }
            a { pointer-events: none; }
          </style>
          <script type="text/javascript">
            function send(type, status) {
              try {
                window.webkit.messageHandlers.mtcaptcha.postMessage({
                  event: type,
                  status: status || {}
                });
              } catch (e) {}
            }

            \(callbackFns)

            var mtcaptchaConfig = {
              \(configBody)
            };

            (function () {
              var service = document.createElement("script");
              service.async = true;
              service.src = "https://service.mtcaptcha.com/mtcv1/client/mtcaptcha.min.js";
              service.onerror = function () {
                send("scriptError", { statusCode: -100, statusDesc: "primary", isVerified: false });
              };
              (document.getElementsByTagName("head")[0] || document.getElementsByTagName("body")[0]).appendChild(service);

              var service2 = document.createElement("script");
              service2.async = true;
              service2.src = "https://service2.mtcaptcha.com/mtcv1/client/mtcaptcha2.min.js";
              service2.onerror = function () {
                send("scriptError", { statusCode: -100, statusDesc: "backup", isVerified: false });
              };
              (document.getElementsByTagName("head")[0] || document.getElementsByTagName("body")[0]).appendChild(service2);
            })();
          </script>
        </head>
        <body>
          <div class="\(escapeHTML(classAttr))"\(idAttr)></div>
        </body>
        </html>
        """
    }

    private static func serialize(_ value: MTCaptchaConfigValue) -> String {
        switch value {
        case .string(let string):
            return "\"\(escapeJS(string))\""
        case .number(let number):
            if number.rounded() == number {
                return String(Int(number))
            }
            return String(number)
        case .bool(let bool):
            return bool ? "true" : "false"
        case .json(let json):
            return json
        }
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else {
            return nil
        }
        return value
    }

    private static func escapeJS(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "\\r")
            .replacingOccurrences(of: "<", with: "\\u003c")
            .replacingOccurrences(of: ">", with: "\\u003e")
            .replacingOccurrences(of: "&", with: "\\u0026")
    }

    private static func escapeHTML(_ value: String) -> String {
        value
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}
