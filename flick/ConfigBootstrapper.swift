import Foundation

enum ConfigBootstrapper {
    private static let configDirectory = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".config/flick", isDirectory: true)
    private static let configFile = configDirectory.appendingPathComponent("config", isDirectory: false)

    static func createDefaultConfigIfNeeded() {
        let fileManager = FileManager.default

        if !fileManager.fileExists(atPath: configDirectory.path) {
            try? fileManager.createDirectory(at: configDirectory, withIntermediateDirectories: true)
        }

        guard !fileManager.fileExists(atPath: configFile.path) else {
            return
        }

        try? defaultConfig.write(to: configFile, atomically: true, encoding: .utf8)
    }

    private static let defaultConfig = """
    # flick config
    # {path} resolves to the selected folder path.

    item = Open Ghostty Here
    action = open-app
    app = /Applications/Ghostty.app
    args = --working-directory={path}

    item = Claude Code Here
    action = open-app
    app = /Applications/Ghostty.app
    args = --working-directory={path} --command=claude
    """
}
