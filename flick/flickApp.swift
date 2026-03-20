import AppKit

@main
final class AppDelegate: NSObject, NSApplicationDelegate {

    private var settingsWindowController: SettingsWindowController?
    private var launchedByURL = false

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // Ensure application(_:open:) is called before didFinishLaunching
        // so launchedByURL flag is set in time.
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        launchedByURL = true
        NSApp.setActivationPolicy(.prohibited)
        for url in urls {
            handleFlickURL(url)
        }
        if settingsWindowController == nil {
            scheduleTermination()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        ConfigBootstrapper.createDefaultConfigIfNeeded()

        if !launchedByURL {
            NSApp.setActivationPolicy(.regular)
            showSettingsWindow()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag && !launchedByURL {
            NSApp.setActivationPolicy(.regular)
            showSettingsWindow()
        }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        settingsWindowController != nil
    }

    // MARK: - Settings Window

    private func showSettingsWindow() {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController()
        }
        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - URL Handling

    private func scheduleTermination() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            NSApp.terminate(nil)
        }
    }

    private func uniqueFileURL(for path: String) -> URL {
        let url = URL(fileURLWithPath: path)
        guard FileManager.default.fileExists(atPath: path) else { return url }
        let dir = url.deletingLastPathComponent()
        let name = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        var counter = 2
        while true {
            let candidate = dir.appendingPathComponent("\(name) \(counter).\(ext)")
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
            counter += 1
        }
    }

    private func handleFlickURL(_ url: URL) {
        guard url.scheme == "flick",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let queryItems = components.queryItems else {
            return
        }

        switch url.host {
        case "open-app":
            guard let app = queryItems.first(where: { $0.name == "app" })?.value else { return }
            let dir = queryItems.first(where: { $0.name == "dir" })?.value
            let args = queryItems.filter { $0.name == "arg" }.compactMap(\.value)
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            if let dir = dir {
                task.arguments = ["-a", app, dir] + (args.isEmpty ? [] : ["--args"] + args)
            } else {
                task.arguments = ["-na", app, "--args"] + args
            }
            try? task.run()

        case "create-file":
            guard let template = queryItems.first(where: { $0.name == "arg" })?.value else { return }
            let fileURL = uniqueFileURL(for: template)
            FileManager.default.createFile(atPath: fileURL.path, contents: nil)
            NSWorkspace.shared.activateFileViewerSelecting([fileURL])

        default:
            break
        }
    }
}
