# Blood on macOS: what works

Measured with Blood 0.0.23 on macOS 26.6, arm64; what we work around was still so in 0.0.26. No C or Objective-C shim has been needed.

## Calling the OS

- Declare what you call in a `shareable extern service` and list every symbol, selector and class in `package.blood`'s `ffi.symbols` (prefix globs work: `"CF*"`, `"NS*"`). `shareable` is what lets worker threads use it.
- Only `main`, a test or a `@c_fn` can `provide` an extern service. Every other function says `needs { Sys }`, all the way up. `Thread.spawn`'s closure uses the service from outside it; it can't `provide` one.
- A handle is `@derive(Copy) @repr(transparent) struct Obj { priv raw: u64 }`. A `NULL`/`nil` result traps unless the return type is `Option<Obj>`; same for passing `nil`. Plain `u64` also works for C pointers, and doesn't trap.
- Messages: `@objc("frame") fn frame(o: Obj) -> CgRect;`, `@objc_class("NSScreen") fn screen_class() -> Obj;`. A flat `@repr(C)` struct returns by value, and passes by value with `move r: CgRect`. No `objc_msgSend` casts needed.
- C constants such as `NSWorkspaceDidActivateApplicationNotification` are addresses: `@c_symbol("X") fn x() -> std.ffi.Ptr<Obj>;`, then read the pointer.
- Reading C memory without `std.Unsafe`: bind `memcpy` once per type, `fn peek_obj(mut dst: Obj, src: std.ffi.Ptr<Obj>, n: u64) = "memcpy";`. `mut dst` passes its address.
- C strings: `c"note:"` literals; `std.ffi.CStr.from_str(s)?` inside `provide { std.mem.Arena } { .. }`.
- A C variadic argument must be marked: `fn fcntl(fd: i32, cmd: i32, ...arg: i32) -> i32`. Unmarked, arm64 passes it where C does not look, and nothing complains.
- `@indirect` (calls through an address) forces `std.Unsafe` onto every `main` above it, so prefer real symbols.

## Private frameworks

SkyLight has no linkable stub in Command Line Tools' search path. A hand-written `vendor/lib/libSkyLight.tbd` naming the framework's install path and the symbols we use links it like any library (`libs: ["SkyLight"], lib_dirs: ["vendor/lib"]`), without `dlopen`. `CGS*` names, `_AXUIElementGetWindow`, `_AXUIElementCreateWithRemoteToken` and `GetProcessForPID` come from public frameworks' stubs.

## Callbacks

- `@c_fn("name") priv fn f(..)` is a C function. Its address: `@c_symbol("name") fn f_ptr() -> std.ffi.CFn<fn(u64, u64) -> ()>;`. It works as an Objective-C method: `objc_allocateClassPair` + `class_addMethod` + `objc_registerClassPair`.
- It runs on any thread C calls it from, and may allocate. It has no way to reach Blood state: there are no globals, and `Shared`/`Channel` handles can't be stored in C memory.
- **A closure can be a C callback, with `mut` captures, for the length of one C call:** an op parameter of closure type taking a trailing `std.ffi.Ctx`, next to an op parameter `ctx: std.ffi.Ctx`. If that "C function" is your own `@c_fn`, it can install the callback, run the run loop, and return when it ends. That is how the event tap's callback runs the key state machine directly:

```blood
fn with_tap(cb: (u64, u32, u64, std.ffi.Ctx) -> u64, ctx: std.ffi.Ctx, mask: u64) -> u64 = "my_tap_body";
@c_fn("my_tap_body") priv fn body(cb: u64, ctx: u64, mask: u64) -> u64 { /* CGEventTapCreate(.., cb, ctx), CFRunLoopRun */ }
```

## Run loop

The main loop pulls instead of being called back, so app state stays an ordinary local:

```blood
loop {
    mac.wait(hub, seconds)          // CFRunLoopRunInMode, returns after a source fires or `hub` is woken
    panel.pump()                    // nextEventMatchingMask:untilDate:nil + sendEvent: until it answers nil
    while mac.next(mut hub) is .Some(n) { .. }
}
```

WindowServer notifications (`News.WindowOrderedIn`, `SpaceChanged`, ...) reach us only in a process that has an `NSApplication` and takes its events, so `panel.pump()` has to run after every `wait`, even while no window of ours is open.

`panel` should therefore call `finishLaunching`, never `[NSApp run]`. Mouse and key events for our windows come back from `panel.pump()` as values.

## A value of a `std.Copy` type parameter isn't copied when it is kept

In `fn pick<T: std.Copy>(all: Vec<T>, mut out: T)`, `for c in all { out = c }` is refused with `unsupported ownership: a value that is kept ... must be owned`. So are `out = x`, `out = all[i]` and `list.push(c)`; `let y = c` and `return c` are fine. Write `out = c.clone()` (seen in 0.0.23 to 0.0.26).

## A package that others depend on has no programs

Since 0.0.26 a `main` in a workspace member that another member lists in `deps` can't `provide` anything that needs a program's
rights, and `blood check` refuses it. So the tools for development are in `pkg/tools`, which nothing depends on.

## Methods of a `priv` type aren't found from another file

With `priv struct D` in `a.blood`, `d.f()` in `b.blood` is refused with `no method .f`, wherever `f` is and whether or not it is
`priv` itself; `priv fn D.f` is only for its own file anyway. A type whose methods are spread over files is declared without
`priv`, as are the methods the other file calls (0.0.25).

## `ui` as an external dependency

It fetches at the toolchain's tag and builds first time (`Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }`). Things that weren't obvious:

- A program that depends on a workspace package using `ui` needs `ui` in its own `deps` too, with that `allow_ffi`/`allow_callbacks`, and `allow_ffi: true` on the package in between. Otherwise: `cannot provide ui.WindowHost: package does not declare capability .Ffi`.
- No window is needed for screenshots: `ui.Window.open(.., .Headless {})`, `Scene.step_host_with`, `present_offscreen`, `screenshot(path)`. For tests, `ui.FakeShell` + `Scene.input_with` routes real clicks and keys. Modifier-only events go through `ui.engine.dispatch_host_event_with` with `EV_MODS`.
- There is no query for the system's light/dark setting; `pkg/settings/appearance.blood` asks CoreFoundation.
- `ui.InputEvent` has no hardware key code (the `HostEvent` does), only the character, so a shortcut recorder has to map characters back to keys with `UCKeyTranslate`.
- Cmd chords owned by the menu bar (Q, W, H, M) never reach the app.
- `ui.kit.slider` takes `ui.tokens` colors (its dark accent is red), so it doesn't fit a Mac-looking window.
- `blood build -o DIR` where `DIR` is an existing directory fails with only `native link failed ... errno 21`.
- Right-to-left: a text leaf under `direction: .RightToLeft` is given `text_align: .Right`, and wrapped text
  aligned that way draws only its first line (the box still has room for all of them). Setting
  `text_align: .Some(.Left)` draws every line, and CoreText still puts Hebrew and Arabic flush right.
  Fixed upstream after 0.0.26 (our #8089): with the next release, try taking it out.

## A bundle with `LSUIElement` gets no Dock icon for its `ui` windows

Since 0.0.27 `ui` takes its activation policy from the bundle, so `riffle settings` would have no Dock icon, menu bar or place
in Cmd-Tab. `settings.run` calls `set_dock_icon_visible(true)` once the window is open. An unbundled program doesn't show the
difference.

## AppKit from Blood (`pkg/panel`)

- No shim: an `NSPanel` subclass, a view with drag-and-drop methods and a menu target are `objc_allocateClassPair` + `class_addMethod` with `@c_fn`s. `objc.ClassBuilder` can't be used outside the Blood repo: `add_method` needs `std.Unsafe`, which a fetched package may never hold (`service_wiring` in 0.0.23).
- Depending on the `objc` package at all makes a workspace-wide `blood check` refuse seven of its definitions, for the same reason. `panel` has its own four-line pool and selector type instead.
- One handle type for objects *and* classes (`objc_getClass("NSPanel")` returns the same `Obj`) saves an `@objc_class` line per class, and a class newer than the running macOS is `None` instead of a crash at launch.
- **AppKit's event queue is the callback channel.** A callback can't reach Blood state, so it posts an application-defined `NSEvent` (`subtype`, `data1`, a point) and returns; `panel.App.next` pulls it like any other event. `postEvent:atStart:` is safe from any thread, so `panel.wake` is too.
- A `@c_fn` can't be called from Blood except in `main`, a test or a library root. To exercise one, send its message.
- A class with a non-object method (`CGPoint` result) needs its own `class_addMethod` binding: the `CFn<..>` type is part of the signature.
- A `CATextLayer` given an `NSAttributedString` that doesn't fit draws *nothing* unless the string has a paragraph style with a truncating line break; `truncationMode` alone only works for plain strings.
- `CGWindowListCreateImageFromArray` still works on macOS 26, and takes window ids front to back. (Tried only from a terminal that has Screen Recording permission.) Put a window of our own behind glass to see it blur something.
- `[f(x) for ..]`, tuples and mixed literals often need a type on the binding (`untyped_literal`): annotate the `let`.

## Threads and sockets

- A `std.sys.Thread.spawn` closure can't use `std.sys.Unix`, even by providing it on the spot. `std.sys.Net` accepts Unix listeners and is shareable; for the peer's uid use `std.os.unix_peer` with `std.os.Libc`.
- A test can only `provide { std.os.Libc }` if its package declares `ffi` (an empty `symbols` list will do).
- `std.test.TempDir` paths under `blood test` are longer than the 103 bytes a Unix socket path can have (135 in 0.0.23, 107 since 0.0.25). Make socket folders with `std.os.temp_dir("/tmp", ..)`.

## macOS input, found while wiring the app

- `CGEventSourceKeyState` with the combined session state (0) says *up* for a held key whose press an active session tap swallowed. The HID state (1) is right. Modifiers are never swallowed, so either will do for them.
- `CGEventPost` at the HID tap goes through every tap, sets both states, and counts as user activity (`HIDIdleTime`).
- A process stopped with `SIGSTOP` in the middle of a tap callback is a fair test of a lost key-up: macOS gives up on the tap, and tells it so once it runs again.
- `screencapture` can bring up the system's question about the terminal's Screen Recording. Capture a window by id through `mac` instead (`e2e.snap.main PID OUT.png`).
- A linear value in a struct field can't be assigned over: `if move std.mem.replace(mut d.tap, .Some(new)) is .Some(old) { .. }`.
- **A process that dies during a capture makes macOS ask the user about Screen Recording.** `CGSHWCaptureWindowList`, like every
  CoreGraphics capture, goes through `replayd`, which looks up who is asking; if that process is gone it logs `Error resolving
  binary path and audit token` and shows the "bypass the system private window picker" question for the app (for the terminal,
  when the app was started from one). Seen on macOS 26.6 when a test sent SIGTERM while the first pictures were taken. So the app
  ends its workers before it exits, on SIGTERM, SIGINT and SIGHUP too, and tests never kill it with SIGKILL while it may capture.
- Carbon hot keys (`RegisterEventHotKey`) arrive while secure input is on, when a tap gets modifier changes but no key presses.
  A press the tap swallows never becomes a hot key.
- The system's Command-Tab panel is a Dock window at level 20 that is on no Space: `CGWindowListCreate` has it, a survey of Spaces
  does not.
- A click in a non-activating panel makes it the key window. If the event is taken off the queue and not passed to `sendEvent:`,
  AppKit doesn't learn of it, and `makeKeyWindow` does nothing from then on. So the panel answers `canBecomeKeyWindow` with yes only
  while it searches.
- A menu-bar item whose button gets a right click through its own action stops reacting to later ones. Take the clicks off the queue,
  and for the menu lend the item one for the length of `performClick:`.
- `std.sys.Signals` isn't shareable, so a thread can't wait on it: `mac.SignalQueue` is a `kqueue` of our own.
- `ui` reports no function key above F12, so the settings can't record one.
- A synthetic mouse event with no modifier flags tells macOS that the held modifiers are up.
