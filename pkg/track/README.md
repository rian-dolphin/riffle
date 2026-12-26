# track

Every app and window the switcher knows, reduced from OS events. No OS access and no user settings: `State.windows`
flags background tabs, phantoms and windowless apps, and `pick` decides which to show.

```blood
let s = track.State.new(own_pid)
let effects = track.reduce(mut s, .Refresh, now_ms)   // at start, and each time the switcher opens
let rows = s.windows()                                 // most recently focused first
```

The caller runs the returned `Effect`s and sends each
answer back as an `Event`. An effect waits `after` ms, and replaces a waiting one in the same slot (`Effect.same_slot`).

## Design

- **Facts and verdicts.** A `Win` holds what the WindowServer, accessibility and events said. `settle` derives from
  that whether it is shown, a tab, a phantom or not a window at all, and is rerun for one app after each event.
- **Any reading repairs any history.** Every query carries when it was sent. Its answer overwrites everything older,
  and loses to events that came later. So a missed notice lasts until the next opening at most (a missed focus change, until the next one).
- **A window on no Space is not a window you can switch to.** Only the selected tab of a window is on a Space, also
  while the window is minimized or its app hidden (measured on macOS 26). So which row stands for a tabbed window
  is a fact, not a guess, and mistaken tab evidence can't hide a real window. Matching tabs to windows only matters
  when tabs are listed separately. AltTab infers the row from the group, which is where most of its fixes went.
- **Focus comes from the app.** Only the front process and the key window it names move the order. A visit is taken
  back when the same app names another window within 250 ms (1 s if the first name came from a read), so nothing has
  to wait for an app to finish raising its windows, or for a read that beat a key-window change.
- **A pick in the switcher is certain** (`Event.Chosen`). It moves the order at once, so the next opening is right
  before the app has answered, and reports that contradict it within 400 ms are late news of earlier switches.
  Whoever is in front after that is read again.
- **What only history knows:** focus order, whether the user has been in an XPC process, and a new tab's 0x0 phase.

## Scenarios left out

| AltTab behaviour | Why not here |
|---|---|
| Two rows are never drawn while a tab switch is half reported | For the milliseconds between "joined" and "left", both tabs are on the Space. The next event fixes it. |
| Tabs matched by title | Hides nothing now, and titles are often all equal. Order of evidence: seen trading places, same tab bar element, same frame, exact count. |
| Fullscreen background tabs found at launch are tabs | A fullscreen window's tab bar can't be read, so they stay phantoms until selected once. Only visible with tabs listed separately. |
| Same-frame tabbed windows on two Spaces (#6146) | Their unselected tabs stay phantoms until selected once. Same reach. |
| 400 ms settle for programmatic focus, 60 ms after input | One 250 ms rule. An app that redirects focus more slowly (WL-04, 310 ms) records both windows; two Cmd+\` within 250 ms record only the second. |
| A click on a window reorders the list before its app answers | The app answers in about 16 ms. One that hangs keeps its last confirmed order. |
| Holding the order while Mission Control is open (#6205) | The window being left can lead for up to a second, then the visit is taken back. |
| A new accessibility element inherits a dead window's place | It would need element equality from the OS layer. The new window moves up when its app names it as the key window. |
| Own windows as destinations | Settings is a separate process, so it is listed like any app. The daemon's panels are ignored. |
| An app that never answers accessibility | Its windows are listed once it names one as its key window, or answers a retry. AltTab has the same limit. |

## Tests

`desk_tests.blood` is a pretend Mac: real windows with tabs, the notices each user action sends, and truthful
answers to queries. `scenario_tests.blood` plays AltTab's real-world cases on it. `property_tests.blood` checks that any
events leave the state sound and any full reading repairs it, and that the list equals the desk after lost notices.
`blood bench pkg/track/`: with 200 windows a focus change takes 0.2 us, a tab switch 3.5 us, a full reading 24 us and
`State.windows` 9 us (M4 Pro, release).
