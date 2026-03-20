import Foundation

struct MenuItemConfig {
    let name: String
    let action: String   // "open-app" (default) or "create-file"
    let app: String?
    let args: [String]
    let icon: String?
    let dir: Bool
}

enum ConfigParser {
    /// The extension's container — host app writes here so the sandboxed extension can read.
    static var configDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/com.elechou.flick.flickFinder/Data/Library/Application Support/flick", isDirectory: true)
    }

    static var configURL: URL {
        configDirectory.appendingPathComponent("config.toml")
    }

    static func parse() -> [MenuItemConfig] {
        guard let content = try? String(contentsOf: configURL, encoding: .utf8) else {
            return []
        }
        return parseContent(content)
    }

    static func parseContent(_ content: String) -> [MenuItemConfig] {
        var items: [MenuItemConfig] = []
        var current: [String: Any]?

        func saveCurrent() {
            guard let dict = current,
                  let name = dict["name"] as? String else { return }
            let action = dict["action"] as? String ?? "open-app"
            let app = dict["app"] as? String
            let args = dict["args"] as? [String] ?? []
            let icon = dict["icon"] as? String
            let dir = dict["dir"] as? Bool ?? false
            if app != nil || action == "create-file" {
                items.append(MenuItemConfig(name: name, action: action, app: app, args: args, icon: icon, dir: dir))
            }
        }

        for line in content.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }

            if trimmed == "[[item]]" {
                saveCurrent()
                current = [:]
                continue
            }

            guard current != nil else { continue }

            let parts = trimmed.split(separator: "=", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let key = parts[0].trimmingCharacters(in: .whitespaces)
            let rawValue = parts[1].trimmingCharacters(in: .whitespaces)

            if rawValue == "true" {
                current?[key] = true
            } else if rawValue == "false" {
                current?[key] = false
            } else if rawValue.hasPrefix("\"") && rawValue.hasSuffix("\"") {
                current?[key] = String(rawValue.dropFirst().dropLast())
            } else if rawValue.hasPrefix("[") && rawValue.hasSuffix("]") {
                let inner = String(rawValue.dropFirst().dropLast())
                let elements = inner.components(separatedBy: ",").compactMap { elem -> String? in
                    let t = elem.trimmingCharacters(in: .whitespaces)
                    if t.hasPrefix("\"") && t.hasSuffix("\"") {
                        return String(t.dropFirst().dropLast())
                    }
                    return nil
                }
                current?[key] = elements
            }
        }
        saveCurrent()
        return items
    }
}
