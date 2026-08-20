# MacNotch

A native macOS menu-bar utility that turns the notch (or, on non-notch
Macs, a small pill under the menu bar) into a Dynamic-Island-style hub:
now-playing controls, a drag-and-drop file shelf, clipboard history, battery
status, the clock, and one-tap quick actions — all local, no network access,
no telemetry.

Built with Swift + SwiftUI/AppKit as a Swift Package. Requires macOS 13
(Ventura) or later and Xcode 15+ to build.

## Features

- **Universal Now Playing** — play/pause/skip and artwork for whatever's
  actually playing (Music, Spotify, Podcasts, Safari, etc.), not just one
  app.
- **File Shelf** — drag files onto the notch to hold them temporarily; drag
  them back out, reveal in Finder, or let them auto-clear after an idle
  timer you set.
- **Clipboard History** — the last 25 things you copied, kept in memory only
  (never written to disk, cleared on quit) — click one to copy it again.
- **Battery** — live percentage, charging state, and time remaining, using
  the public IOKit power-source API.
- **Quick Actions** — toggle Dark Mode, adjust volume, and run any of your
  own Shortcuts.app automations (Do Not Disturb, mic mute, whatever you've
  built) — no private APIs involved for any of this.
- **Adaptive geometry** — detects the real notch size on notched MacBooks;
  falls back to a small pill on external displays and non-notch Macs
  instead of pretending a notch exists where there isn't one.
- **Modular** — every module above can be turned off individually in
  Settings.
- **Click-through by design** — the overlay window only intercepts mouse
  events inside the pill/expanded shape itself, so Control Center, the
  clock, and everything else near the notch stays clickable.

## Why this is better than a typical single-purpose notch app

Most notch utilities pick one trick (media controls, *or* a file shelf,
*or* HUD replacements) and hard-code it. MacNotch treats each of those as
an independent, toggleable module sharing one shell, adds a clipboard
history and a "run any Shortcut" quick action that most competitors don't
have, and is upfront in code and docs about exactly which parts use
public, documented APIs versus Apple's undocumented MediaRemote framework
— so if the latter ever breaks, everything else keeps working instead of
the whole app going down with it.

## Project layout

```
macnotch/
  Package.swift
  Sources/MacNotch/
    App/            App entry point, AppDelegate, shared AppEnvironment
    Notch/           Notch geometry detection, panel window, view model
    Views/           SwiftUI views (container, collapsed/expanded, settings)
    Views/Modules/   One view per module (now playing, shelf, clock, …)
    Managers/        Battery, file shelf, clipboard, preferences, login item,
                      quick actions, and the MediaRemote bridge
  Resources/
    Info.plist       Used when packaging as a .app (see below)
  scripts/
    build-app.sh     Packages the built executable into MacNotch.app
```

## Building & running

This is a plain Swift Package, so Xcode can open it directly:

```bash
open Package.swift   # or: xed .
```

Then hit Run. For a quick command-line iteration loop:

```bash
swift run
```

`swift run` launches the app as a raw executable — good for development,
but a couple of features (the login item, a custom app icon, a stable
bundle identity) only work correctly once it's packaged as a real `.app`:

```bash
./scripts/build-app.sh release
open build/MacNotch.app
```

The first time Quick Actions run, macOS will prompt for Automation
permission to control "System Events" (needed for the AppleScript-based
Dark Mode toggle and volume control) — approve it once in System Settings
→ Privacy & Security → Automation.

> This repository was scaffolded and written in a Linux sandbox with no
> macOS/Xcode toolchain available, so the Swift code here has **not** been
> compiled or run yet. It's written carefully against documented AppKit/
> SwiftUI/IOKit APIs and should build cleanly on macOS 13+/Xcode 15+, but
> please open an issue (or just fix it) if something doesn't compile —
> especially `MediaRemoteBridge.swift`, see the caveat below.

## A note on the Now Playing module

There is no public API for "what's currently playing, system-wide" on
macOS — Control Center's own Now Playing widget, and every open-source
notch utility that shows one, gets this from Apple's private
`MediaRemote.framework`. `MediaRemoteBridge.swift` talks to it via
`dlopen`/`dlsym` rather than linking against it directly, and every call
site checks `isLoaded`/`isAvailable` first. If Apple changes or restricts
this in a future macOS release, the Now Playing card just shows "Nothing
playing" — the rest of the app (file shelf, clipboard, battery, clock,
quick actions) is unaffected, since it's all built on stable public APIs.

## Privacy

MacNotch makes no network requests and collects no analytics. The file
shelf lives in `~/Library/Application Support/MacNotch/Shelf`; clipboard
history lives in memory only and disappears when the app quits.

## Roadmap

- Global click-outside-to-collapse and Escape-to-collapse (currently
  collapse is hover/click driven only, since the panel intentionally never
  becomes key window)
- A calendar "next event" module via EventKit
- Global hotkey to summon the expanded view without hovering
- Code-signed, notarized releases + Sparkle auto-update
- Per-app icon in the Now Playing card

## License

MIT — see [LICENSE](LICENSE).
