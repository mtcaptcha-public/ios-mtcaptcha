import Foundation

enum MTCaptchaJSON {
    /// Parses a JSON object/array literal and returns a re-serialized form.
    /// Rejects trailing junk so values like `{}; fetch(...)` cannot become executable script.
    static func sanitizedObjectOrArrayLiteral(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.first == "{" || trimmed.first == "[" else {
            throw MTCaptchaConfigurationError.invalidJSON("Value must be a JSON object or array")
        }
        guard let data = trimmed.data(using: .utf8) else {
            throw MTCaptchaConfigurationError.invalidJSON("Invalid UTF-8")
        }

        let parsed: Any
        do {
            parsed = try JSONSerialization.jsonObject(with: data, options: [])
        } catch {
            throw MTCaptchaConfigurationError.invalidJSON(error.localizedDescription)
        }

        guard JSONSerialization.isValidJSONObject(parsed) else {
            throw MTCaptchaConfigurationError.invalidJSON("JSON must be an object or array")
        }

        if containsTrailingJunk(trimmed) {
            throw MTCaptchaConfigurationError.invalidJSON("Trailing content after JSON is not allowed")
        }

        let encoded = try JSONSerialization.data(withJSONObject: parsed, options: [.sortedKeys])
        return String(decoding: encoded, as: UTF8.self)
    }

    private static func containsTrailingJunk(_ text: String) -> Bool {
        var depth = 0
        var inString = false
        var escaped = false
        var ended = false

        for ch in text {
            if ended {
                if ch.isWhitespace { continue }
                return true
            }

            if inString {
                if escaped {
                    escaped = false
                } else if ch == "\\" {
                    escaped = true
                } else if ch == "\"" {
                    inString = false
                }
                continue
            }

            switch ch {
            case "\"":
                inString = true
            case "{", "[":
                depth += 1
            case "}", "]":
                depth -= 1
                if depth == 0 {
                    ended = true
                }
            default:
                break
            }
        }

        return false
    }
}

public enum MTCaptchaConfigurationError: Error, LocalizedError, Equatable {
    case invalidJSON(String)

    public var errorDescription: String? {
        switch self {
        case .invalidJSON(let message):
            return "Invalid captcha configuration JSON: \(message)"
        }
    }
}
