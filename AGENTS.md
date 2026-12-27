# Working here

Read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) first. Blood is new: read its skill before writing any (`blood guide list`, and the reference checkout your task names). Don't guess syntax; `blood show`/`blood map --sig` print exact signatures.

- **Blood first.** All logic in Blood. C or Objective-C only where Blood's FFI truly can't do it, in the smallest possible shim, with a comment saying why.
- **Pure packages** have `caps: []` and tests in `*_tests.blood`. Port AltTab's behaviour and its test cases, not its code structure. Drop everything about Pro, licensing, telemetry, crash reports and AltTab's updater. Our only word on updates is a line in the menu when GitHub has a newer release: nothing is downloaded or installed, and no other network request is made.
- **Simplify.** AltTab has years of layered workarounds. Keep the rule each one protects; don't keep the layers. Aim for a fraction of its line count.
- `pub` on what other packages use, `priv` on the rest. Comments state OS behaviour, measured facts and invariants, never what the code already says.
- **Git:** small commits with plain messages (`keys: parse shortcut strings`), no attribution lines. Push often: `git fetch origin && git rebase origin/main && git push origin HEAD:main`. Before each push, `blood test pkg/<yours>/ && blood check pkg/<yours>/ && blood lint pkg/<yours>/` pass. `blood check` over the whole workspace passes too, and must stay that way. Only edit your own package; if `model` or another package needs a change, make the smallest one, in its own commit, and say so in your report.
- **This is someone's working Mac.** Never quit, kill, close, minimize, move or hide anything you didn't start. Test window actions on windows of apps you launched yourself, and close them after. Synthetic input only in brief, bounded runs aimed at your own windows. Any event tap you run must exit by itself within seconds. Don't change system settings, TCC, login items or `defaults` outside this app's own domain. Leave no process running.
- Hit a Blood compiler or library bug? Make a minimal repro, work around it, and record it in `docs/blood-notes.md`. Don't open issues upstream.
