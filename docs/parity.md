# Compared with AltTab

What AltTab 11.12 does, and whether this app does it. Left out on purpose: the Pro tier and its tips, telemetry,
crash reports, the feedback form and auto-update. Defaults are the same as AltTab's.

**Not tried on real hardware:** trackpad swipes and their haptic feedback, more than one display, and input methods
such as Japanese or Chinese (dead keys are tested). Also not tried: how VoiceOver sounds, and the newest settings
window additions ("Add an app from disk" and the trackpad gesture note), which have not been seen on screen.

States: **works**, **differs** (on purpose), **partly**, **missing**. They come from reading the code and its tests.

## Opening and switching

| Feature | State | Note |
|---|---|---|
| Up to nine shortcuts, stepping forward and back, key repeat | works | |
| On release: switch, do nothing or search, also per shortcut | works | |
| Command-Tab in place of the system's switcher | works | |
| Shortcuts while a password field or Secure Keyboard Entry is active | missing | The keys go to the system instead; AltTab keeps working |
| Trackpad swipe to open and to move, haptic feedback | works | Untested |
| Note about conflicting system gestures | works | Untested |

## Which windows are listed

| Feature | State | Note |
|---|---|---|
| All apps, the active one, the others, or what is under the cursor | works | |
| All, visible or other Spaces | works | |
| All screens or the switcher's | works | Untested |
| Minimized, hidden, fullscreen windows and apps without one: show, hide or last | differs | Fullscreen windows can also go last |
| Order: recently used, recently created, alphabetical, by Space | works | |
| One window per app; tabs as one window or several | works | |
| Exceptions: hide an app's windows, by title too | works | |
| Exceptions: let an app keep the shortcuts, also only in fullscreen | works | |
| AltTab's default exceptions | works | |
| Editing exceptions: add a running app, one from disk or a bundle ID | partly | No app icons; names only for running apps |

## Appearance

| Feature | State | Note |
|---|---|---|
| Thumbnails, app icons and titles styles | works | |
| Small, medium, large and automatic size | works | |
| Light, dark or system theme | works | |
| Style, size, theme and preview per shortcut | works | |
| Show on the active screen, the one with the mouse or the one with the menu bar | partly | "Menu bar" picks the screen in use, not the main display. Untested |
| What titles say, and where they are cut | works | |
| Delay before the switcher appears | differs | Up to 2 s on the slider instead of 0.9 s |
| Fade out; preview fade in | works | |
| Preview of the selected window | partly | None for a minimized window or a hidden app |
| Status icons, Space numbers, Dock badges, mark for apps without windows | works | |
| Tooltips on cut titles, status icons and window buttons | missing | |
| Capturing windows in the background can be turned off | works | |
| Without Screen Recording, app icons instead of thumbnails | works | |

## While the switcher is open

| Feature | State | Note |
|---|---|---|
| Arrow keys, mouse hover, cursor follows focus | works | |
| Vim keys | differs | A clash with another key shows a warning; AltTab asks to unassign it |
| Keys to switch, cancel, close, minimize, fullscreen and hide, all rebindable | works | |
| Quit app key | partly | A second press does not force quit. Finder is never quit |
| Buttons on the window under the mouse | partly | Finder shows a quit button that does nothing |
| Middle click closes a window or quits an app without windows | partly | Does not quit an app without windows |
| Click to switch, click outside to cancel, scrolling | works | |
| Drag a file onto a window to open it there, or wait to switch to it | partly | Waits 1 s instead of 2, and switches even if the file is dragged away again |
| Search titles and apps, with typos forgiven and matches highlighted | works | |

## The app

| Feature | State | Note |
|---|---|---|
| Start at login | works | |
| Show or hide the menu bar icon | partly | It cannot be removed by Command-dragging it away |
| Six menu bar icons | partly | Only two shapes, plain or tinted |
| Menu bar menu | partly | A right click does not open the switcher |
| Reminder in the menu that Screen Recording is off | missing | The permissions window is in the menu |
| Guided first launch | partly | Asks for permissions; no tutorial |
| Opening the app again shows the settings | works | |
| 21 languages, right-to-left included | differs | A new language applies at once, without a restart |
| VoiceOver | works | Untested |
| Settings search | works | |
| Recording shortcuts, with warnings about clashes | works | |
| Export, import and reset settings | differs | The file is TOML. AltTab's exported file cannot be opened |
| Copy the settings of an installed AltTab | works | |

## Command line

| AltTab | State | Note |
|---|---|---|
| `--list`, `--detailed-list` | differs | `list` and `list --json`; Spaces are not listed |
| `--focus=ID` | works | `focus ID` |
| `--focusUsingLastFocusOrder=N` | missing | A script can take `focus_order` from `list --json` |
| `--show=N` | partly | `show N`; running it again does not step to the next window |
| `--hide` | missing | |
