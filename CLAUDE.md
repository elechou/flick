# flick - Minimal Finder Right-Click Extension

A truly open-source Finder context menu extension for macOS. Right-click a folder → open Ghostty or Claude Code there.

## Project Info

- **Project Name**: flick
- **Bundle Identifier**: elechou.flick
- **Extension Bundle ID**: elechou.flick.flickFinder
- **Language**: Swift (pure AppKit, no SwiftUI)
- **Deployment Target**: macOS 14.0+
- **License**: MIT

## Architecture

```
flick/
├── flick.xcodeproj
├── flick/                           # Host app (headless background-only)
│   ├── flickApp.swift               # AppDelegate entry point, URL scheme handler
│   ├── ConfigBootstrapper.swift   # Creates default ~/.config/flick/config if missing
│   ├── Info.plist                 # LSBackgroundOnly + LSUIElement + flick:// URL scheme
│   ├── flick.entitlements           # Empty (no sandbox, no app group)
│   └── Assets.xcassets/
├── flickFinder/                     # FinderSync Extension target
│   ├── FinderSync.swift           # Right-click menu, delegates to host via flick:// URL
│   ├── Info.plist                 # NSExtension config
│   └── flickFinder.entitlements     # Sandbox + home-relative-path read for ~/.config/flick/
```

Two targets:
- **flick** (host app): Headless background-only process. Receives `flick://` URL scheme calls from the extension, spawns Ghostty via `Process`, then auto-terminates after 1 second. **No UI, no window, no dock icon.**
- **flickFinder** (FinderSync Extension): Loaded by Finder automatically. Adds "Open Ghostty Here" and "Claude Code Here" to right-click menu. Delegates actions to host app via `flick://` URL scheme (sandboxed extensions cannot spawn processes directly).

### Communication Flow

```
Finder right-click → flickFinder (FinderSync extension)
  → NSWorkspace.shared.open(flick://ghostty?path=/some/folder)
  → flick host app (AppDelegate) receives URL
  → Process("/usr/bin/open -na Ghostty --args --working-directory=/some/folder")
  → Host app auto-terminates after 1s
```

### Why URL Scheme?

FinderSync extensions are sandboxed — they cannot use `Process`/`NSTask` to spawn apps with arguments. The extension delegates to the unsandboxed host app via `flick://` custom URL scheme.

### Why Headless Host App?

The host app exists solely to execute `Process` calls on behalf of the sandboxed extension. It runs with:
- `LSBackgroundOnly = true` + `LSUIElement = true` in Info.plist
- `NSApp.setActivationPolicy(.prohibited)` at launch
- `suppressUI()` aggressively closes any windows on every lifecycle event
- Auto-terminates 1 second after handling a URL

This ensures **zero UI flash** — no dock icon, no window, no menu bar.

## Current Menu Items (Hardcoded)

Two items in `flickFinder/FinderSync.swift`:

1. **Open Ghostty Here** → `open -na /Applications/Ghostty.app --args --working-directory={path}`
2. **Claude Code Here** → same + `--command=/Users/shou/.local/bin/claude`

## Config File

Location: `~/.config/flick/config`

`ConfigBootstrapper.swift` creates a default config on first launch. Config parsing for dynamic menu items is **not yet implemented** — menu items are currently hardcoded in `FinderSync.swift`.

## Build & Test

1. Select the **flick** scheme, `⌘R` to build and run
2. Go to System Settings → General → Login Items & Extensions → Added Extensions → enable flick
3. If extension doesn't appear: `pluginkit -e use -i elechou.flick.flickFinder`
4. Open Finder → right-click any folder → should see "Open Ghostty Here" and "Claude Code Here"

> **NOTE: After rebuilding, you MUST kill the old host app process before testing.**
> The old `flick` process may still be running in the background and will handle URL scheme calls with stale code.
> ```bash
> killall flick
> ```
> Then right-click in Finder again — macOS will launch the freshly built binary.

## Known Issues & Gotchas

1. **Stale background process**: After rebuild, the old `flick` host app may still be running. `killall flick` before testing. This is the #1 cause of "my changes aren't working."

2. **macOS Sequoia 15.0 bug**: FinderSync extension settings UI was missing. Fixed in 15.2. Use `pluginkit` as workaround.

3. **Free signing**: Extension may stop loading after system updates. Re-build in Xcode (`⌘R`) to fix.

4. **Sandbox**: Extension cannot directly spawn arbitrary processes. That's why we use the `flick://` URL scheme to delegate to the host app.

5. **`{path}` with spaces**: Paths containing spaces are handled correctly because `URLComponents` encodes the path as a query parameter. The host app receives the decoded path.

6. **Claude binary path**: Currently hardcoded to `/Users/shou/.local/bin/claude` in `flickApp.swift`.

## Reference Projects

- **RClick** (`https://github.com/wflixu/RClick`) — Swift FinderSync Extension
- **OpenInTerminal** (`https://github.com/Ji4n1ng/OpenInTerminal`) — "Open terminal here" use case
- **TermHere** (`https://github.com/hbang/TermHere`) — Minimal FinderSync implementation
- **FiScript** (`https://github.com/Mortennn/FiScript`) — Custom script execution from context menu
