# Architecture

One binary, `riffle`, with two roles:

- **Daemon** (`riffle`, no arguments): menu-bar app without a Dock icon. Tracks windows, taps the keyboard, shows the switcher.
- **Settings** (`riffle settings`): a separate process with a `pkg/ui` window. It edits the config file; the daemon watches that file and reloads. A settings crash or hang can't affect switching.

Other verbs (`riffle list|focus|show|...`) talk to the running daemon over a Unix socket.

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
| `update` | pure | whether GitHub's answer names a newer release, and that release's page |
| `awake` | pure | "Keep Mac Awake": off, on or until when, its state file, lengths of time, expiry; the root helper for a shut lid, as text |
| `mac` | native | CoreFoundation, CoreGraphics, Accessibility, SkyLight, event taps, capture, workspace, run loop, permissions, login item, keeping the Mac awake |
| `panel` | native | `NSApplication`, the switcher panel and its layers, the preview panel, the menu-bar item |
| `settings` | native | the settings window |
| `ipc` | sockets | command-line parsing, the request protocol, the daemon's Unix socket server and its client |
| `riffle` | app | `main`: the loop, the shared `Board`, sessions, picture cache, config file, command line |
| `e2e` | test | a driver and a test app: the real daemon, synthetic keys, windows of its own |
| `tools` | development | programs that show or print what `mac`, `panel` and `settings` do: `probe`, `live`, `demo`, `shots` |

Dependencies point down this list's order only: pure packages depend on `model` (and `prefs` where they need
settings), native packages on pure ones, `riffle` on everything.

## Threads

| Thread | Does | Never |
|---|---|---|
| main | owns all state (`Daemon`): `track`, the session, the panel, the config | waits on another app |
| `riffle.input` | the event tap: runs `keys` on each event and decides on the spot whether it is ours | waits, except for the `Board` lock |
| 6 Accessibility workers | reads and actions, each app always on the same one | |
| 1 WindowServer worker, 3 picture workers | surveys, the app list, badges; captures and icons | |
| the socket's | one command-line request at a time, answered by main | |

`Board` is what the tap and main share, behind a mutex that is only held for microseconds and never around an OS
call: the key state machine, the queue of orders for main, and the few facts the tap needs (search on, the field has
the keyboard, the app in front keeps the shortcuts, where the panel is). The tap updates "search on" itself, so a key
typed before main has looked is still judged right. Each opening has a serial number: closing an old one can't hit the
next, which the tap may already have opened.

## Data flow

```
key press -> tap: keys.Machine -> Board.orders, ring the bell
main loop: hub.wait -> take_orders -> panel events -> notices -> socket -> timers -> refresh
  open:    pick.rows -> pick.Selection                     (nothing is drawn yet)
  due:     layout.grid -> panel.show -> captures           (after the display delay, if still open)
  release: panel.hide -> mac.focus -> track Chosen         (in that order)
OS notices -> mac.Notice -> track.Event -> track.reduce -> effects, run after their delay -> workers -> notices
```

- **Orders come first.** All waiting orders are carried out before anything is drawn, so a tap that is released at once
  never shows the panel.
- **A switch we make is certain.** `track.Chosen` moves the order at once; late news of earlier switches can't undo it.
- **Pictures.** The panel opens with the cached ones, or icons, and swaps in fresh ones as they arrive: the selected
  window's first, then those in view. The cache holds 64 MB and drops what was used longest ago. A window that is
  left is captured in the background if the settings allow it.
- **Typing in search.** Letters are the panel's own text field's, so dead keys, input methods, the caret and paste work.
  The panel becomes the key window without activating the app, and the tap lets text keys through once it is. Until
  then (a few milliseconds) and if it never is, the tap keeps them and sends them as commands, so no letter can reach
  the app in front. While an input method composes, every key is its own.
- **Clicks outside** the panel are swallowed by a tap that is switched on only while the panel is up.
- **Command-Tab.** The system's is off only while a shortcut needs it, our tap runs and no password field has the
  keyboard. A helper process switches it on again however the daemon ends.
- **If main gets stuck,** the tap notices after three seconds that nobody takes its orders: it cancels the session, lets
  every key and click through and switches the system's Command-Tab on, until main is back.
- **Once a second** main looks at what macOS doesn't announce: the config file, permissions, secure input.
- The shortcuts are off only while the settings window records one: it says so over the socket.
- **Secure input** keeps key presses from the tap, not modifier changes. Until it ends, Carbon hot keys stand in for the
  chords that open and step, and feed the same state machine.
- **Quitting** goes through the main loop however it is asked for, so no capture is cut off (see blood-notes). A thread
  waits for SIGTERM, SIGINT and SIGHUP, and ends the process itself when the main one doesn't react in 1.5 s.
- **A newer release** is a line in the menu, nothing more. Twenty seconds after the start or a wake-up, and then once a
  day by the calendar, a `curl` child asks GitHub's API for the latest release, for 10 s and 256 KB at most; main looks at
  it once a second and never waits. Any failure means no news until the next day. This is the app's only network request,
  it names nobody but "Riffle", and `check_for_updates = false` under `[general]` stops it. The link is built from our
  own address and the three numbers of the tag. Quitting kills the child; if we are killed, its 10 s run out.
- **Keep Mac Awake** is one `PreventUserIdleSystemSleep` assertion, which macOS ends with the process. What the user wants
  is in the file `awake` beside the socket, there only while it is on: quitting leaves it, and the next start takes the
  assertion again, before and without the permission to control apps. The end is a time of the calendar, looked at once a
  second; if the clock is set back, at most the length asked for starts again. The menu and `riffle awake` call it on
  only while the assertion is held. One that is refused (a dash in the menu), or a file that can't be changed, is tried
  again every second.
- **A shut lid** needs `pmset -a disablesleep 1`, which only root can set, which stays set, and which also vetoes the sleep
  macOS itself wants for an empty battery or a hot Mac. So a root helper (`awake/helper.blood`, a shell script under launchd)
  owns both the setting and those two reasons to end it, and works without Riffle.
  - *Request*: the target text of the symbolic link `request/wish`, in a folder of the user's inside root's. Root only calls
    `readlink` on it, which opens nothing and is bounded; the shell has no open without following links. The text is compared,
    never run. Riffle looks at it every second, and rewrites it if it differs or if the helper hasn't acted in
    10 s, as launchd's `WatchPaths` can miss a change. Once running, the helper reads it every 5 s by itself.
  - *Its files*: `held` exists while the setting is its own; only then is it undone, also by the next helper after a crash or
    restart. `paused` says why it isn't in force. It exits when nothing is wanted, and with an error on SIGTERM, after giving
    sleep back, so launchd starts it again unless the job was taken away.
  - *Hangs*: anything the helper calls can hang, such as a look at an app on a dead network volume, or `readlink` if the user
    mounts one over `request`. A second process gives each turn 60 s, then allows sleep and kills the helper, which launchd
    starts again. Every look comes before the call that turns sleep off, so one that still hangs doesn't get that far. Only a
    `pmset -a disablesleep 0` that hangs itself can't be helped.
  - *Heat*: it pauses at thermal pressure 3 of `OSThermalNotification.h` (trapping). 4 (sleeping) is where macOS would force
    sleep, 2 (heavy) is what long hard work reaches. It resumes at 1, and after a low battery only
    with the charger; the two are kept apart, so neither flaps nor ends the other. What can't be read pauses it while that lasts.
  - *Installing* is one `do shell script ... with administrator privileges` in an `osascript` child. The scripts are arguments,
    never files. It replaces an earlier installation, another user's too. A new Riffle goes on with an older helper until the
    user next turns the lid mode on. What the user chooses while the password prompt is open wins over what it was opened
    for; whatever would need a second prompt is refused until the first is done.
  - *Removing*: with the app gone for ten minutes the helper removes itself, files by name only, as `request` is the user's. It
    only runs while something is wanted, after a change of `request` and when the Mac starts, so an app deleted with the lid
    mode off is noticed at the next start.
  - *The menu* shows a check mark only while macOS says that sleep is off (`awake.Signs`).
- **The permission to control apps** has a new name and place since macOS 27, and another since 27.3; `model.ControlEra`
  says which applies. Up to 26 a click on Grant brings macOS's prompt, and System Settings only when there can't be one.
  From 27 on it always does both, as the prompt may not come; from 27.3 on, asking is what lists Riffle under "Recently
  Requested". The service behind it (`kTCCServiceAccessibility`, `AXIsProcessTrusted`) is the same.
- **A grant from 27 on** may go unheard by the process that waits for it. So while it is missing, a fresh copy
  (`__control-access`) is asked every 2 s with the permissions window open, else every 10 s, and answers by its exit code.
  If 3 s after a grant this process hasn't heard of it itself or its tap doesn't run, it quits and has macOS open Riffle
  again with `__reopened`; one started so never does that again. Access to chosen apps only counts as none.
- Coordinates are global, top-left origin, in points everywhere except inside `panel`.

Measured on an M4 Pro, macOS 26.6, without a display delay. Key press to panel shown: 20 to 30 ms after a rest, 2 ms
when opened again within a second. Release to the focus request being sent: 2 to 10 ms; to the other app saying it has
the keyboard, 18 ms on average. Turning search on takes 10 to 70 ms, and at times 0.5 s, before
the field has the keyboard: AppKit waits on the main thread for `CursorUIViewService`, which draws the badge at the text cursor.
Keys typed meanwhile are kept in order. Idle: under 0.1% of a core, 25 to 35 MB.

## Environment

For tests: `RIFFLE_CONFIG` names the config file; the socket moves beside it and login items are left alone.
`RIFFLE_SECONDS` makes the daemon quit by itself. `RIFFLE_TRACE` prints openings, switches and their timings.
`RIFFLE_UPDATE_FEED` is the `http` or `file` address asked about updates in place of GitHub; with `RIFFLE_CONFIG` and
without it, nobody is asked. `e2e.update.main` tests that against a server of its own, without touching the keyboard.
`e2e.awake.main` tests Keep Mac Awake the same way, asking `pmset -g assertions`.
With `RIFFLE_CONFIG` the lid helper, `osascript` and the sleep setting are `helper`, `osascript` and `sleep-off` beside that
config, so a test never asks for a password. `awake`'s tests run the helper's text with its paths replaced; the installed copy
sets its own `PATH` and uses nothing from its environment.
`RIFFLE_MACOS`, such as `27.3`, is the macOS version whose name and steps for the permission to control apps are shown.
`FILE.no-control` and `FILE.no-record` beside that config act as a missing permission, `FILE.no-tap` as a refused event
tap, and `FILE.stall` makes the main thread hang while it exists, for 30 s at most.

## Differences from AltTab

- No Pro tier, licensing, telemetry or crash reporting. Every feature is on.
- No auto-update: the menu says when there is a newer release, and links to it.
- Settings are a TOML file you can edit, version and sync, reloaded when saved.
- The settings window is its own process.
