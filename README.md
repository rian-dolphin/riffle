# alttab-blood

A window switcher for macOS, written in [Blood](https://github.com/anomalyco/blood). It is a rewrite of
[AltTab](https://github.com/lwouis/alt-tab-macos), not a line-by-line port.

**Status:** under construction. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Build and install

Requirements:

- macOS 15 or later on Apple Silicon.
- Command Line Tools (`xcode-select --install`). Xcode is not needed.
- Blood 0.0.23 ([install instructions](https://github.com/anomalyco/blood)).

Build the app bundle:

```sh
scripts/bundle.sh                 # builds alttab.main in release mode, writes dist/AltTab Blood.app
scripts/bundle.sh --out ~/Desktop # write the bundle somewhere else
```

The script signs the bundle ad hoc unless `SIGN_IDENTITY` names a certificate. Ad hoc signatures
change on every build, so macOS asks for Accessibility and Screen Recording again after each rebuild.
To avoid that, create a local certificate with `scripts/signing-identity.sh` (it prints the steps)
and build with `SIGN_IDENTITY="AltTab Blood Local Signing" scripts/bundle.sh`.

Copy `dist/AltTab Blood.app` to `/Applications` yourself if you want it there. The script does not install it.

First run and permissions:

1. Open the app. It has no Dock icon; it lives in the menu bar.
2. macOS asks for Accessibility (to focus windows) and Screen Recording (to draw window previews).
   Grant both in System Settings > Privacy & Security, then quit and reopen the app.

Do not run it at the same time as AltTab. Both take the same keyboard shortcuts, so one of them
will miss the keys. Quit AltTab first (or quit this app) before you test.

## Licence

GPL-3.0, like AltTab. See [LICENSE.md](LICENSE.md).
