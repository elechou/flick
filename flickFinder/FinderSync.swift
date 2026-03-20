import Cocoa
import FinderSync

class FinderSync: FIFinderSync {
    override init() {
        super.init()
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
    }

    // MARK: - Context Menu

    override func menu(for menuKind: FIMenuKind) -> NSMenu {
        let menu = NSMenu(title: "flick")

        let ghostty = NSMenuItem(title: "Ghostty",
                                 action: #selector(openGhostty(_:)),
                                 keyEquivalent: "")
        ghostty.image = appIcon(for: "/Applications/Ghostty.app")
        menu.addItem(ghostty)

        let claude = NSMenuItem(title: "Claude Code",
                                action: #selector(openClaude(_:)),
                                keyEquivalent: "")
        claude.image = appIcon(for: "/Applications/Claude.app")
        menu.addItem(claude)

        return menu
    }

    // MARK: - Helpers

    private func appIcon(for path: String) -> NSImage? {
        let icon = NSWorkspace.shared.icon(forFile: path)
        icon.size = NSSize(width: 16, height: 16)
        return icon
    }

    private func getTargetPath() -> String? {
        if let items = FIFinderSyncController.default().selectedItemURLs(),
           let first = items.first {
            var isDir: ObjCBool = false
            if FileManager.default.fileExists(atPath: first.path, isDirectory: &isDir),
               isDir.boolValue {
                return first.path
            }
            return first.deletingLastPathComponent().path
        }
        return FIFinderSyncController.default().targetedURL()?.path
    }

    private func sendToHost(action: String, path: String) {
        var components = URLComponents()
        components.scheme = "flick"
        components.host = action
        components.queryItems = [URLQueryItem(name: "path", value: path)]
        if let url = components.url {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Actions

    @objc func openGhostty(_ sender: NSMenuItem) {
        guard let path = getTargetPath() else { return }
        sendToHost(action: "ghostty", path: path)
    }

    @objc func openClaude(_ sender: NSMenuItem) {
        guard let path = getTargetPath() else { return }
        sendToHost(action: "claude", path: path)
    }
}
