# flick - Minimal Finder Right-Click Extension

A truly open-source Finder context menu extension for macOS. Right-click a folder → open Ghostty or Claude Code there.

## Project Info

- **Project Name**: flick
- **Bundle Identifier**: com.elechou.flick
- **Extension Bundle ID**: com.elechou.flick.flickFinder
- **Language**: Swift (pure AppKit, no SwiftUI)
- **Deployment Target**: macOS 26.0+
- **License**: MIT

## Architecture

```
flick/
├── flick.xcodeproj
├── flick/                           # Host app
│   ├── flickApp.swift               # AppDelegate: URL scheme handler + settings window
│   ├── SettingsWindowController.swift # Settings UI (shown on direct launch)
│   ├── ConfigBootstrapper.swift     # Creates default config in extension container
│   ├── ConfigParser.swift           # Parses config (host app version, writes to extension container)
│   ├── Info.plist                   # LSUIElement + flick:// URL scheme
│   ├── flick.entitlements           # Empty (no sandbox, no app group)
│   └── Assets.xcassets/
├── flickFinder/                     # FinderSync Extension target
│   ├── FinderSync.swift             # Right-click menu, delegates to host via flick:// URL
│   ├── ConfigParser.swift           # Parses config (extension version, reads from own container)
│   ├── Info.plist                   # NSExtension config
│   └── flickFinder.entitlements     # Sandbox only (no special file exceptions)
```

Two targets:
- **flick** (host app): Dual-mode — when launched via URL scheme, handles the action headlessly and auto-terminates; when launched directly, shows a settings window. Not sandboxed.
- **flickFinder** (FinderSync Extension): Loaded by Finder automatically. Reads config to build dynamic right-click menu. Delegates actions to host app via `flick://` URL scheme. Sandboxed.

### Communication Flow

```
Finder right-click → flickFinder (FinderSync extension)
  → NSWorkspace.shared.open(flick://open-app?app=...&arg=...)
  → flick host app (AppDelegate) receives URL
  → Process("/usr/bin/open -na <app> --args <args>")
  → Host app auto-terminates after 1s (if no settings window open)
```

### Why URL Scheme?

FinderSync extensions are sandboxed — they cannot use `Process`/`NSTask` to spawn apps with arguments. The extension delegates to the unsandboxed host app via `flick://` custom URL scheme.

### Host App Dual Mode

The host app detects how it was launched:
- **Via URL scheme** (`flick://`): Sets activation policy to `.prohibited` (invisible), handles the URL, auto-terminates after 1s. Zero UI flash.
- **Direct launch** (double-click / `⌘R`): Sets activation policy to `.regular`, shows settings window with extension status and configured menu items.

## Config File

**Location**: Extension's sandbox container
- Host app writes to: `~/Library/Containers/com.elechou.flick.flickFinder/Data/Library/Application Support/flick/config`
- Extension reads from: `$NSHomeDirectory/Library/Application Support/flick/config` (same file, since `NSHomeDirectory()` returns the container path in sandbox)

`ConfigBootstrapper.swift` creates a default config on first launch. Menu items are dynamically parsed from config by both the host app (for settings display) and the extension (for right-click menu).

### Config Format

```
# Comments start with #
# {path} is replaced with the selected folder path at runtime.

item = Ghostty
app = /Applications/Ghostty.app
arg = --working-directory={path}

item = Claude Code
app = /Applications/Ghostty.app
arg = --working-directory={path}
arg = --command=/bin/zsh -lc /Users/shou/.local/bin/claude
```

Keys: `item` (starts a new entry), `app` (application path), `arg` (single argument), `args` (space-separated arguments).

## Build & Test

1. Select the **flick** scheme, `⌘R` to build and run
2. Go to System Settings → General → Login Items & Extensions → Added Extensions → enable flick
3. If extension doesn't appear: `pluginkit -e use -i com.elechou.flick.flickFinder`
4. Open Finder → right-click any folder → should see configured menu items

> **NOTE: After rebuilding, you MUST kill the old host app process before testing.**
> The old `flick` process may still be running in the background and will handle URL scheme calls with stale code.
> ```bash
> killall flick
> ```
> Then right-click in Finder again — macOS will launch the freshly built binary.

> **NOTE: After rebuilding the extension, you may need to restart Finder:**
> ```bash
> killall Finder
> ```
> macOS caches extension binaries aggressively. Killing `flickFinder` alone is not enough — Finder must be restarted to load the new binary.

## Known Issues & Gotchas

1. **Stale background process**: After rebuild, the old `flick` host app may still be running. `killall flick` before testing. This is the #1 cause of "my changes aren't working."

2. **Stale extension binary**: After rebuild, `killall Finder` to force Finder to load the new extension binary. Just killing `flickFinder` is not sufficient — macOS keeps using the cached binary.

3. **macOS Sequoia 15.0 bug**: FinderSync extension settings UI was missing. Fixed in 15.2. Use `pluginkit` as workaround.

4. **Free signing**: Extension may stop loading after system updates. Re-build in Xcode (`⌘R`) to fix.

5. **Sandbox**: Extension cannot directly spawn arbitrary processes. That's why we use the `flick://` URL scheme to delegate to the host app.

6. **`{path}` with spaces**: Paths containing spaces are handled correctly because `URLComponents` encodes the path as a query parameter. The host app receives the decoded path.

7. **macOS 26: `homeDirectoryForCurrentUser` returns container path in sandbox**: On macOS 26, `FileManager.default.homeDirectoryForCurrentUser` returns the sandbox container path (same as `NSHomeDirectory()`), NOT the real home directory. This broke the previous `~/.config/flick/config` approach. Solution: config now lives inside the extension's sandbox container, written by the unsandboxed host app.

8. **macOS 26: `temporary-exception` entitlements no longer work**: The `com.apple.security.temporary-exception.files.home-relative-path.read-only` entitlement is silently ignored on macOS 26. Sandboxed extensions cannot read from `~/.config/` even with this entitlement. Do not rely on temporary file exceptions.

9. **NSWindow does not auto-resize to fit auto-layout content**: When creating an NSWindow with height 0 and relying on auto-layout constraints, the window will NOT auto-resize. You must explicitly call `contentView.layoutSubtreeIfNeeded()` + `window.setContentSize(contentView.fittingSize)` after setup.

10. **Apple Developer App ID limit**: Free/dev accounts can create at most 10 App IDs per 7 days. App Group entitlements require new App IDs. If you hit this limit, you cannot add App Group capabilities until the cooldown expires.

## Reference Projects

- **RClick** (`https://github.com/wflixu/RClick`) — Swift FinderSync Extension
- **OpenInTerminal** (`https://github.com/Ji4n1ng/OpenInTerminal`) — "Open terminal here" use case
- **TermHere** (`https://github.com/hbang/TermHere`) — Minimal FinderSync implementation
- **FiScript** (`https://github.com/Mortennn/FiScript`) — Custom script execution from context menu
