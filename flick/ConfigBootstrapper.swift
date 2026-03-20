import Foundation

enum ConfigBootstrapper {
    static func createDefaultConfigIfNeeded() {
        let configURL = ConfigParser.configURL

        guard !FileManager.default.fileExists(atPath: configURL.path) else {
            return
        }

        // Ensure the directory exists
        let dir = configURL.deletingLastPathComponent()
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        try? defaultConfig.write(to: configURL, atomically: true, encoding: .utf8)
    }

    private static let defaultConfig = """
    # flick config
    # {path} is replaced with the selected folder path at runtime.

    # [[item]]
    # name = "New .md"
    # action = "create-file"
    # args = ["{path}/untitled.md"]

    # [[item]]
    # name = "Ghostty"
    # app = "/Applications/Ghostty.app"
    # args = ["--working-directory={path}"]

    [[item]]
    name = "Warp"
    app = "/Applications/Warp.app"
    dir = true

    [[item]]
    name = "VS Code"
    app = "/Applications/Visual Studio Code.app"
    dir = true

    [[item]]
    name = "Claude"
    app = "/Applications/Ghostty.app"
    icon = "/Applications/Claude.app"
    args = ["--working-directory={path}", "--command=/bin/zsh -lc /Users/shou/.local/bin/claude"]
    """
}
