import Cocoa
import FinderSync

class FinderSync: FIFinderSync {

    private var menuItems: [MenuItemConfig] = []

    override init() {
        super.init()
        FIFinderSyncController.default().directoryURLs = [URL(fileURLWithPath: "/")]
        menuItems = ConfigParser.parse()

        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(reloadConfig),
            name: .init("com.elechou.flick.reloadConfig"),
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
    }

    @objc private func reloadConfig() {
        menuItems = ConfigParser.parse()
    }

    // MARK: - Context Menu

    override func menu(for menuKind: FIMenuKind) -> NSMenu {
        let menu = NSMenu(title: "flick")

        for (index, item) in menuItems.enumerated() {
            let menuItem = NSMenuItem(
                title: item.name,
                action: #selector(menuItemClicked(_:)),
                keyEquivalent: ""
            )
            menuItem.tag = index
            if let iconPath = item.icon ?? item.app {
                menuItem.image = appIcon(for: iconPath)
            }
            menu.addItem(menuItem)
        }

        return menu
    }

    // MARK: - Actions

    @objc func menuItemClicked(_ sender: NSMenuItem) {
        guard let path = getTargetPath(),
              sender.tag >= 0,
              sender.tag < menuItems.count else { return }
        let item = menuItems[sender.tag]
        sendToHost(item: item, path: path)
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

    private func sendToHost(item: MenuItemConfig, path: String) {
        var components = URLComponents()
        components.scheme = "flick"
        components.host = item.action
        var queryItems: [URLQueryItem] = []
        if let app = item.app {
            queryItems.append(URLQueryItem(name: "app", value: app))
        }
        if item.dir {
            queryItems.append(URLQueryItem(name: "dir", value: path))
        }
        for arg in item.args {
            let expanded = arg.replacingOccurrences(of: "{path}", with: path)
            queryItems.append(URLQueryItem(name: "arg", value: expanded))
        }
        components.queryItems = queryItems
        if let url = components.url {
            NSWorkspace.shared.open(url)
        }
    }
}
