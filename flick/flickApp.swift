import AppKit

@main
final class AppDelegate: NSObject, NSApplicationDelegate {

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.prohibited)
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        suppressUI()
        ConfigBootstrapper.createDefaultConfigIfNeeded()
        let event = NSAppleEventManager.shared().currentAppleEvent
        if event?.eventClass != AEEventClass(kInternetEventClass) {
            scheduleTermination()
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        suppressUI()
        for url in urls {
            handleFlickURL(url)
        }
        scheduleTermination()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        suppressUI()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        suppressUI()
        return false
    }

    func application(_ application: NSApplication, shouldSaveApplicationState coder: NSCoder) -> Bool {
        false
    }

    func application(_ application: NSApplication, shouldRestoreApplicationState coder: NSCoder) -> Bool {
        false
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        false
    }

    private func scheduleTermination() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            NSApp.terminate(nil)
        }
    }

    private func suppressUI() {
        NSApp.windows.forEach { window in
            window.orderOut(nil)
            window.close()
        }
        NSApp.hide(nil)
    }

    private func handleFlickURL(_ url: URL) {
        guard url.scheme == "flick",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems,
              let path = queryItems.first(where: { $0.name == "path" })?.value else {
            return
        }

        switch url.host {
        case "ghostty":
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            task.arguments = [
                "-na",
                "/Applications/Ghostty.app",
                "--args",
                "--working-directory=\(path)",
            ]
            try? task.run()

        case "claude":
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            task.arguments = [
                "-na",
                "/Applications/Ghostty.app",
                "--args",
                "--working-directory=\(path)",
                "--command=/bin/zsh -lc /Users/shou/.local/bin/claude",
            ]
            try? task.run()

        default:
            break
        }
    }
}
