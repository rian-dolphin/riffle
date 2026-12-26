# Architecture

One binary, `alttab`, with two roles:

- **Daemon** (`alttab`, no arguments): menu-bar app without a Dock icon. Tracks windows, taps the keyboard, shows the switcher.
- **Settings** (`alttab settings`): a separate process with a `pkg/ui` window. It edits the config file; the daemon watches that file and reloads. A settings crash or hang can't affect switching.

Other verbs (`alttab list|focus|show|...`) talk to the running daemon over a Unix socket.

## Packages

Pure packages have `caps: []`, no FFI, and unit tests. Native ones hold no decisions worth testing: they
turn OS state into `model` values and `model` values into OS calls.

| Package | Kind | Holds |
|---|---|---|
| `model` | pure | `App`, `Window`, `Screen`, `Space`, `Rect`, `WindowAction` |
| `prefs` | pure | the settings types, defaults, TOML in and out, import of AltTab's own preferences |
| `keys` | pure | shortcut parsing and display, key codes, the keyboard and trackpad state machines, key repeat |
| `track` | pure | the event reducer: windows, apps, focus order, tab groups, phantom detection, admission |
| `pick` | pure | which windows to show, in what order, exceptions, search, and the selected row |
| `layout` | pure | tile grid geometry, appearance sizes, panel placement, title truncation |
| `mac` | native | CoreFoundation, CoreGraphics, Accessibility, SkyLight, event taps, capture, workspace, run loop, permissions, login item |
| `panel` | native | `NSApplication`, the switcher panel and its layers, the preview panel, the menu-bar item |
| `settings` | native | the settings window |
| `ipc` | sockets | command-line parsing, the request protocol, the daemon's Unix socket server and its client |
| `alttab` | app | wiring, `main` |

Dependencies point down this list's order only: pure packages depend on `model` (and `prefs` where they need
settings), native packages on pure ones, `alttab` on everything.

## Data flow

```
OS callbacks (AX, SkyLight, NSWorkspace, event tap)
  -> mac: decode into track.Event / keys.Input
  -> main thread: track.reduce(state, event) -> effects
  -> on shortcut: pick.rows(state, prefs) -> layout.grid(...) -> panel.show(...)
  -> on release: mac.focus(window)
```

- State lives on the main thread. Accessibility calls can block on a hung app, so they run on worker threads and post results back.
- The event tap must never wait on anything: it runs the `keys` state machine and nothing else.
- Coordinates are global, top-left origin, in points everywhere except inside `panel`.

## Differences from AltTab

- No Pro tier, licensing, telemetry, crash reporting or auto-update. Every feature is on.
- Settings are a TOML file you can edit, version and sync, reloaded when saved.
- The settings window is its own process.
