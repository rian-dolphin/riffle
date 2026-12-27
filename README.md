# Riffle

Riffle is a window switcher for macOS, written in [Blood](https://github.com/anomalyco/blood). It is a rewrite of
[AltTab](https://github.com/lwouis/alt-tab-macos), not a line-by-line port.

Hold a key, tap another, and pick any window from a panel of live thumbnails. It works, but it is young: nobody
has used it every day yet. [docs/parity.md](docs/parity.md) compares it with AltTab feature by feature, and
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) says how it is built.

## What it does

- Up to nine shortcuts, each with its own rules: which apps, Spaces and screens to list, what to do with minimized,
  hidden and fullscreen windows and apps without one, and in what order.
- Three styles (thumbnails, app icons, titles), four sizes, light and dark.
- While it is open: arrows or vim keys, close, minimize, fullscreen, hide and quit from the keyboard or the mouse,
  drop a file on a window, and type to search titles and apps.
- Exceptions per app: leave its windows out, or let it keep the shortcuts.
- A trackpad swipe can open it (not tried on a real trackpad yet).
- Settings in a window or in a text file, which is read again whenever it is saved.
- 21 languages, right-to-left ones included. Much of the text was machine-translated and needs a native speaker's eye.
- Works without Screen Recording, with app icons for thumbnails.

## Keys

The defaults are AltTab's: hold Option and tap Tab. Release to switch. Add Shift to go back. Option and the key above
Tab goes through the windows of the app in front.

While the panel is open: arrows to move, Return to switch, Escape to leave, `W` close, `M` minimize, `F` fullscreen,
`H` hide the app, `Q` quit the app, `S` search.

A shortcut with Command and Tab replaces the system's own switcher for as long as the app runs. The system's comes back
when it quits or dies. While a password field has the keyboard, macOS hides most keys from every app: opening, stepping
and releasing still work then, but Escape and the other keys don't.

## Settings

Open them from the menu-bar icon, with `riffle settings`, or by opening the app again. They are kept in
`~/.config/riffle/config.toml` (`$XDG_CONFIG_HOME` is honoured), written with every setting and its choices on
the first run. A file with a syntax error is ignored until it is fixed. For example:

```toml
[appearance]
style = "app_icons"             # thumbnails | app_icons | titles
window_display_delay_ms = 50

[controls]
vim_keys = true

[[shortcuts]]                   # every window
hold = "cmd"
next = "tab"

[[shortcuts]]                   # the windows of the app in front, on this Space
hold = "cmd"
next = "`"
apps = "active"
spaces = "visible"

[[exceptions]]                  # a remote desktop gets the keys while it is fullscreen
bundle_id = "com.apple.ScreenSharing"
ignore = "fullscreen"
```

`riffle import-alttab` copies the settings of AltTab into this file.

## Command line

The binary is in the app: `Riffle.app/Contents/MacOS/riffle`.

```text
riffle                          run the switcher
riffle settings                 open the settings window
riffle list [--json]            print the open windows
riffle focus <WINDOW>           switch to a window from the list
riffle action <ACTION> <WINDOW> close, minimize, fullscreen, hide or quit
riffle show [N]                 open the switcher for shortcut N, and leave it open
riffle import-alttab            copy AltTab's settings
riffle quit                     stop the switcher
```

## Download

This is an early preview, tested on one Mac. You need an Apple Silicon Mac with macOS 15 or later.

1. Download `Riffle-<version>.zip` from the [latest release](https://github.com/rian-dolphin/riffle/releases/latest)
   and unzip it.
2. Move `Riffle.app` to the Applications folder and open it. macOS says it can't verify the app, because it isn't
   notarized by Apple. Close that message without moving the app to the Trash.
3. If you trust the download, open System Settings > Privacy & Security, scroll down to Security and click
   Open Anyway. The button is there for about an hour after you tried to open the app. Confirm, and enter your login
   password. macOS asks this once per version. Apple describes it
   [here](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).
4. Riffle shows a window that asks for two permissions, both under System Settings > Privacy & Security: Accessibility,
   to switch windows, and Screen Recording ("Screen & System Audio Recording"), to draw their thumbnails. It works
   without the second, with app icons instead.
   [First run and permissions](#first-run-and-permissions) has the details.

To check the download, get `Riffle-<version>.zip.sha256` from the same release, put it beside the zip and run this in
that folder. It should say `OK`. (Safari may unzip the file by itself and move the zip to the Trash.)

```sh
shasum -a 256 -c Riffle-*.zip.sha256
```

Once a day Riffle asks GitHub whether there is a newer release and, if so, says so in its menu. It downloads and
installs nothing by itself. This is Riffle's only network request, and it sends no identifiers. Turn it off with
`check_for_updates = false` under `[general]`, or in Settings > General.

### Updating

The app is signed ad hoc, without an Apple developer certificate, so macOS takes each version for a different app. The
permissions of the old one don't carry over, even though System Settings still shows them switched on. To update:

1. Quit Riffle and replace it in Applications with the new version.
2. Clear the old permissions in Terminal. These commands affect only Riffle:

   ```sh
   tccutil reset Accessibility io.github.rian-dolphin.riffle
   tccutil reset ScreenCapture io.github.rian-dolphin.riffle
   ```

   Removing Riffle from both lists in System Settings with the minus button should do the same, but we haven't
   tested that.
3. Open the new version and go through steps 3 and 4 above again.

## Build and install

Requirements:

- macOS 15 or later on Apple Silicon.
- Command Line Tools (`xcode-select --install`). Xcode is not needed.
- Blood 0.0.23 ([install instructions](https://github.com/anomalyco/blood)).

Build the app bundle:

```sh
scripts/bundle.sh                 # builds riffle.main in release mode, writes dist/Riffle.app
scripts/bundle.sh --out ~/Desktop # write the bundle somewhere else
```

The script signs the bundle ad hoc unless `SIGN_IDENTITY` names a certificate. Ad hoc signatures
change on every build, so permissions given to an earlier build don't apply to the new one, even though System
Settings still shows them switched on. Quit the app and build with `scripts/bundle.sh --reset-permissions` to clear
them, then grant them again.
To avoid that, create a local certificate with `scripts/signing-identity.sh` (it prints the steps)
and build with `SIGN_IDENTITY="Riffle Local Signing" scripts/bundle.sh`.

Copy `dist/Riffle.app` to `/Applications` yourself if you want it there. The script does not install it.

`scripts/release.sh` builds the zip of a release and its checksum from the last commit, and checks both. It publishes
nothing.

### First run and permissions

1. Open the app. It has no Dock icon; it lives in the menu bar.
2. macOS asks for Accessibility (to focus windows) and Screen Recording (to draw window previews).
   Grant them from the window the app shows. It starts working as soon as Accessibility is on; macOS may only
   apply Screen Recording once the app is opened again.
3. The app adds itself to the login items. Turn that off in its settings.

Do not run it at the same time as AltTab. Both take the same keyboard shortcuts, so one of them
will miss the keys. Quit AltTab first (or quit this app) before you test.

## Tests

`blood check`, `blood lint` and `blood test` cover the whole workspace. `scripts/e2e.sh` drives the real app with
synthetic keys against windows of its own. It takes over the keyboard and mouse for about five minutes, so it refuses to start while
someone is using the Mac, stops when someone touches it, and sends no input unless a test window is in front. It switches
the system's Command-Tab off for a few seconds at a time and checks that it is on again.

Never tried: trackpad swipes, input methods such as Japanese or Chinese, more than one display, and pasting into the
search field.

## Licence

Riffle is based on [AltTab](https://github.com/lwouis/alt-tab-macos) by lwouis and contributors, rewritten in Blood in
December 2026. It includes translations from AltTab. It is not affiliated with or endorsed by the AltTab project.

GPL-3.0. See [LICENSE.md](LICENSE.md).
