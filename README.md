# Riffle

https://github.com/user-attachments/assets/71c1f9d1-b17c-47a8-a1c7-2e57331aeb24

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
- [Keep the Mac awake](#keep-mac-awake), for some hours or until you turn it off, if you like also with its lid shut.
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

## Keep Mac Awake

Not in the 0.1.1 download yet: until the next release, [build it](#build-and-install) to have it.

In the menu-bar icon's menu: until you turn it off, or for 1, 2, 4 or 8 hours. The item has a check mark while Riffle
really keeps the Mac awake, and says until when. `riffle awake on --for 1h30m` does the same with any time up to a week.

It stops the sleep that comes from leaving the Mac alone. The display may still turn off. It lasts through quitting or
updating Riffle, a crash and a restart of the Mac: while Riffle isn't running the Mac may sleep, and the next time it
starts, it goes on.

It does **not** keep the Mac awake or running when:

- the lid is shut, unless you turn on [Stay Awake With the Lid Shut](#with-the-lid-shut),
- you or an app put it to sleep, as with Apple menu > Sleep,
- the battery runs low,
- macOS restarts to install an update.

### With the lid shut

**Shutting the lid puts the Mac to sleep, also while Keep Mac Awake is on**, unless you choose Stay Awake With the Lid Shut
in the same menu, or run `riffle awake lid on`. The menu says which it is: a check mark means that macOS really has sleep
turned off, a dash that you want it but it isn't so at the moment, and the line below why. `riffle awake` says the same.

**Keep the Mac out of a bag while this is on.** It goes on running in there and can overheat.

Only an administrator can turn that sleep off. So the first time, macOS asks for an admin password, and Riffle installs a
small helper that runs as root:

- `/Library/LaunchDaemons/io.github.rian-dolphin.riffle.lid.plist`, which has macOS start it,
- `/Library/Application Support/Riffle/`, with the helper itself, a [shell script](pkg/awake/helper.blood) you can read, and
  the folder `request`, where Riffle leaves word of what you want.

The helper sets `pmset -a disablesleep 1`, which turns off all sleep, so Apple menu > Sleep shouldn't work meanwhile either.
When the lid is shut it turns the display off, unless another one is in use. It doesn't need Riffle to run, so the Mac also
stays awake when Riffle quits or crashes, or while you update it. After a restart it goes on by itself, but with FileVault
nothing runs until somebody unlocks the disk. It gives sleep back, and puts the Mac to sleep if the lid is shut:

- when you turn it or Keep Mac Awake off, or the time is up,
- while the Mac runs on battery and that is down to 20%, until the charger is connected,
- while the Mac is so hot that macOS is close to putting it to sleep, until it has cooled down,
- while the battery or the heat can't be read,
- when Riffle.app has been gone from its place for ten minutes. The helper then also removes itself.

While the lid mode is off the helper doesn't run. So if you delete Riffle then, the helper stays until the Mac next starts, and
removes itself ten minutes after that. If something it asks macOS hangs, it lets the Mac sleep after a minute and starts over.

If the menu says it isn't working, look for Riffle, or `riffle-lid-helper`, in System Settings > General > Login Items &
Extensions, and allow it to run in the background.

`riffle awake lid remove` takes everything away again, and asks for the password once more. By hand:

```sh
sudo launchctl bootout system/io.github.rian-dolphin.riffle.lid
sudo pmset -a disablesleep 0
sudo rm -r "/Library/Application Support/Riffle" /Library/LaunchDaemons/io.github.rian-dolphin.riffle.lid.plist
```

## Command line

The binary is in the app: `Riffle.app/Contents/MacOS/riffle`.

```text
riffle                          run the switcher
riffle settings                 open the settings window
riffle list [--json]            print the open windows
riffle focus <WINDOW>           switch to a window from the list
riffle action <ACTION> <WINDOW> close, minimize, fullscreen, hide or quit
riffle show [N]                 open the switcher for shortcut N, and leave it open
riffle awake                    say whether Riffle keeps the Mac awake
riffle awake on [--for 2h]      keep it awake, until turned off or for a time
riffle awake lid on             cover a shut lid too; the first time this takes an admin password
riffle awake lid off            let a shut lid put it to sleep again
riffle awake lid remove         remove the helper that took the password
riffle awake off                let it sleep again
riffle import-alttab            copy AltTab's settings
riffle quit                     stop the switcher
```

## Download

This is an early preview, tested on one Mac. You need an Apple Silicon Mac with macOS 15 or later.
Riffle is developed and tested on macOS 26.6.
<!-- TODO: finalize once the macOS 27.3 trial is done, e.g. "... and has been tried on 27.3." Until then, the 27.x steps below are untested. -->

1. Download `Riffle-<version>.zip` from the [latest release](https://github.com/rian-dolphin/riffle/releases/latest)
   and unzip it.
2. Move `Riffle.app` to the Applications folder and open it. macOS says it can't verify the app, because it isn't
   notarized by Apple. Click Done, not Move to Trash.
3. If you trust the download, open System Settings > Privacy & Security, scroll down to Security and click
   Open Anyway. The button is there for about an hour after you tried to open the app. Confirm, and enter your login
   password. macOS asks this once per version. Apple describes it
   [here](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac).
4. Riffle shows a window that asks for two permissions: one to switch windows, whose
   [name depends on your macOS](#first-run-and-permissions), and Screen Recording, to draw thumbnails.

To check the download, get `Riffle-<version>.zip.sha256` from the same release, put it beside the zip and run this in
that folder. It should say `OK`. (Safari may unzip the file by itself and move the zip to the Trash.)

```sh
shasum -a 256 -c Riffle-*.zip.sha256
```

### First run and permissions

Open the app. It has no Dock icon; it lives in the menu bar. It shows a window that asks for two permissions, both
under System Settings > Privacy & Security.

**1. To switch windows** (required). macOS has three names for this permission:

| Your macOS | Name | What to do |
|---|---|---|
| 26 and earlier | Accessibility | Turn on the switch for Riffle. |
| 27.0 to 27.2 | Device Control and Data Access | Turn on the switch for Riffle. |
| 27.3 and later | System & App Protection Override | Follow the steps below. |

On macOS 27.3 and later:

1. Open System Settings > Privacy & Security > System & App Protection Override.
2. Click **+** and pick Riffle, under Recently Requested or in Applications.
3. Click **Override System Protections** (Apple's support page calls it Bypass System Protections). Don't click the
   highlighted **Choose Apps**: that limits Riffle to the apps you pick.
4. Click **OK** on each of the five warnings.
5. Click **Allow System & App Protection Override** and confirm with Touch ID or your password.

macOS shows the same warnings for every app that asks for this; [Apple explains them](https://support.apple.com/149699).
The list called Accessibility on 27.3 is only for assistive tools, and Riffle can't be added to it.

**2. Screen Recording** ("Screen & System Audio Recording"), to draw thumbnails. Optional: without it Riffle shows app
icons. macOS may only apply it once the app is opened again.

Riffle starts working as soon as the first permission is on. It also adds itself to the login items; turn that off in
its settings.

Don't run it at the same time as AltTab. Both take the same keyboard shortcuts, so one of them will miss the keys.

### What Riffle does with that access

The permission is broad: macOS would let an app that has it see and control nearly everything. Riffle uses it to:

- Watch the keyboard with an event tap, which receives every key press, to catch its shortcuts and the keys you press
  while the switcher is open. Other keys are passed on and not recorded. It also handles mouse clicks while the
  switcher is open, and trackpad gestures if you set one to open it.
- List apps and windows: titles, tabs, positions, whether they are minimized or fullscreen, and the badges on Dock
  icons.
- Act on what you choose: focus, close, minimize or fullscreen a window, hide or quit an app (or force quit one that
  has stopped responding, when you ask it to quit again), open a dropped file, and move the pointer if you set it to
  follow focus.

Window titles, search text and thumbnails are kept in memory and not sent anywhere. On disk Riffle keeps its settings
file, a socket for its [command line](#command-line), a marker for unfinished setup and, while they are on, notes of
[Keep Mac Awake](#keep-mac-awake) and its lid mode. Other programs running as you
can use that socket, or the command line, to list your window titles and act on windows. If you start Riffle with
`RIFFLE_TRACE` set, it also prints titles and search text to its error output, for debugging.

Riffle runs as you, never as root. If you choose [Stay Awake With the Lid Shut](#with-the-lid-shut), a helper that does run
as root is installed. It uses neither permission, and takes three things from Riffle: on or off, until when, and where the
app is.

Once a day Riffle asks GitHub whether there is a newer release and, if so, says so in its menu. It downloads and
installs nothing by itself. This is Riffle's only network request, and it sends no identifiers. Turn it off with
`check_for_updates = false` under `[general]`, or in Settings > General.

### Updating

The app is signed ad hoc, without an Apple developer certificate, so macOS takes each version for a different app. The
permissions of the old one don't carry over, even though System Settings still shows them switched on. To update:

1. Quit Riffle and replace it in Applications with the new version.
2. Clear the old permissions. The Terminal commands affect only Riffle.

   **macOS 27.2 and earlier:**

   ```sh
   tccutil reset Accessibility io.github.rian-dolphin.riffle
   tccutil reset ScreenCapture io.github.rian-dolphin.riffle
   ```

   Removing Riffle from both lists in System Settings with the minus button should do the same, but we haven't
   tested that.

   **macOS 27.3 and later** (untested): in System Settings > Privacy & Security > System & App Protection Override,
   select Riffle and remove it with the minus button. For thumbnails, also run the `ScreenCapture` command above.
3. Open the new version. Do the Open Anyway step again, then [grant the permissions](#first-run-and-permissions)
   again; on 27.3 and later that means adding Riffle with **+** and going through the warnings once more.

## Build and install

Requirements:

- macOS 15 or later on Apple Silicon.
- Command Line Tools (`xcode-select --install`). Xcode is not needed.
- Blood 0.0.28 ([install instructions](https://github.com/anomalyco/blood)). If `blood build` crashes with `SIGSEGV`, it may have
  picked up an old Homebrew LLVM ([#8825](https://github.com/anomalyco/blood/issues/8825)): point `BLOOD_LIBLLVM` at a newer one.

Build the app bundle:

```sh
scripts/bundle.sh                 # builds riffle.main in release mode, writes dist/Riffle.app
scripts/bundle.sh --out ~/Desktop # write the bundle somewhere else
```

The script signs the bundle ad hoc unless `SIGN_IDENTITY` names a certificate. Ad hoc signatures
change on every build, so permissions given to an earlier build don't apply to the new one, even though System
Settings still shows them switched on. Quit the app and build with `scripts/bundle.sh --reset-permissions` to clear
them, then grant them again. On macOS 27.3 and later, remove Riffle from System & App Protection Override by hand
(see [Updating](#updating)).
To avoid that, create a local certificate with `scripts/signing-identity.sh` (it prints the steps)
and build with `SIGN_IDENTITY="Riffle Local Signing" scripts/bundle.sh`.

Copy `dist/Riffle.app` to `/Applications` yourself if you want it there. The script does not install it.

`scripts/release.sh` builds the zip of a release and its checksum from the last commit, and checks both. It publishes
nothing.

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
