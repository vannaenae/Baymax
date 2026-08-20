# MacNotch

A native macOS menu-bar utility that turns the notch — or, on non-notch
Macs, a small pill under the menu bar — into a productivity/media/system
dashboard: profiles, an app launcher, calendar & reminders, a to-do list,
quick notes, a Pomodoro timer, day progress, universal now-playing controls,
live weather, wellbeing reminders, in-notch alerts, dev-tool connectors
(GitHub/GitLab/Bitbucket/Jira/AI coding sessions), a file shelf with
zip/convert/AirDrop/eject, window snapping, Bluetooth device info, and
system stats — each independently toggleable per profile.

Built with Swift + SwiftUI/AppKit as a Swift Package. Requires macOS 14
(Sonoma) or later, Xcode 15+, and runs on both Apple Silicon and Intel.

> **This repository was written in a Linux sandbox with no macOS/Xcode
> toolchain available**, so none of this Swift code has been compiled or
> run yet. It's written carefully against documented AppKit/SwiftUI/
> IOKit/EventKit/ServiceManagement/IOBluetooth APIs and should build on
> macOS 14+/Xcode 15+, but it needs a real first build-and-fix pass on a
> Mac. Please open an issue (or just fix it) if something doesn't compile.

## Feature matrix

macnotch.io's own feature list is long — here's exactly how each part maps
onto what's in this repo, including the handful of things that turned out
not to be honestly buildable as described.

### 💻 Productivity — implemented
Dashboard with custom profiles · app & folder launcher · Shortcuts actions
(via the existing Quick Actions/Shortcuts runner) · Calendar & Reminders
glance · Reminders-synced to-do list · Quick Notes · customizable Pomodoro ·
Day Progress (day/week/year bars) · a keyboard shortcut to summon the notch.

**Screen Time**: implemented as an honest substitute, not the real thing.
Apple doesn't expose per-app Screen Time data to ordinary third-party
apps — it's gated behind a Family Controls/DeviceActivity entitlement Apple
grants only to parental-control-class apps. `ScreenTimeManager` instead
tracks how long the Mac has seen mouse/keyboard activity today, which is
what's actually possible without that entitlement.

### 🎵 Media — implemented, consolidated
Spotify, Apple Music, Plex, VLC, NetEase Cloud Music, and VOX are **all
covered by one universal Now Playing module**, not six separate
integrations — on macOS they all report to the same system media-remote
layer, so building one bespoke integration per app would just be the same
code six times. Playback controls and artwork work for whichever one of
them is actually playing.

**Not implemented**: a true audio visualizer (would need a system audio
tap and real-time FFT — a meaningfully separate feature from "now playing"
that didn't fit this pass).

### 🌤️ Daily Tools — implemented
Live weather with hourly/7-day forecasts, UV index, humidity, wind,
pressure, and sunrise/sunset, via [Open-Meteo](https://open-meteo.com) — a
free API needing no account, unlike WeatherKit's paid entitlement. Water
tracking, movement breaks, guided breathing, and 20-20-20 eye breaks are
all in the Wellbeing module.

**Not implemented**: a specific "desk stretches" content library — movement
breaks fire the reminder; what you do with it is up to you.

### 🔔 Notifications — platform-limited, read this one
**There is no public macOS API that lets any third-party app read the
system Notification Center's contents.** That's true for MacNotch and
every app like it — a "mirror all your notifications" feature would
require either a private daemon or Accessibility-tree scraping of
NotificationCenter.app's own UI, which breaks on every macOS visual
refresh and isn't implemented here on purpose. What MacNotch does instead:
collect the alerts *it itself* generates (low battery, Pomodoro done, a
wellbeing reminder, etc.) into one glanceable in-notch list, backed by real
native notifications via `UserNotifications` so you see them even
collapsed.

### 🤖 AI + Coding — implemented, one honest workaround
GitHub/GitLab/Bitbucket pull requests and Jira issues are real REST API
connectors — enter your own personal access token (stored in Keychain,
never UserDefaults or iCloud) in Settings. LLM translation supports both
OpenAI (your key) and a local Ollama server (no key, nothing leaves your
machine).

**Claude Code / Cursor Agent sessions**: there's no public API or socket
these tools expose for a third-party menu-bar app to hook into. Instead,
MacNotch watches a small JSON status file (default
`~/.macnotch/ai-session.json`, configurable in Settings) that *your own*
tooling — e.g. a Claude Code hook script — keeps updated:

```json
{
  "tool": "Claude Code",
  "state": "waiting_for_approval",
  "summary": "Refactoring NotchWindowController",
  "pendingPrompt": "Run `rm -rf build/`?",
  "updatedAt": "2026-08-20T13:00:00Z"
}
```
MacNotch can *display* a pending allow/deny prompt this way, but it can't
inject your answer back into another app's terminal session — you still
respond there.

### 📁 File Workflow — implemented
Drag-and-drop shelf, AirDrop (via `NSSharingService`), zip/unzip (via the
system `zip`/`ditto` binaries), image format conversion (via ImageIO),
Open With…, Reveal in Finder, Move to Trash, and ejecting removable
volumes — all from a shelf item's context menu.

**Not implemented**: cloud transfers (iCloud Drive/Dropbox/Google Drive
each need their own SDK/API integration — out of scope for this pass).

### 🪟 Window Management — implemented, simpler than "live drag preview"
Halves, thirds, quarters, and maximize, applied via the public
Accessibility API (`AXUIElement`) — the same mechanism apps like Rectangle
use. This version is a **grid picker** in the expanded notch (or your own
hotkey via Shortcuts), not live drag-to-screen-edge detection with a
preview overlay — that needs a global mouse-drag monitor and its own
rendering layer, noted in Roadmap below.

### 🎧 System Controls — implemented, with one real gap flagged
Paired Bluetooth device list and connection state (public `IOBluetooth`
API); CPU/RAM/storage (public Mach `host_statistics`/volume-capacity
APIs); brightness (public `IODisplay` parameter API) and volume sliders in
Quick Actions.

**Per-device Bluetooth battery %** (AirPods, Magic Keyboard/Mouse,
controllers) has no public API — this reads it the same best-effort way
several open-source Bluetooth-battery tools do, from an IOKit registry
property Control Center itself relies on; if a device doesn't expose it,
you'll just see no percentage rather than a guess.

**Brightness/volume "HUD"**: implemented as sliders inside Quick Actions,
not as a replacement for macOS's own on-screen HUD triggered by the F-keys
— that needs a system-wide key event tap (Input Monitoring permission),
noted in Roadmap.

### ⚙️ Customization
Every module can be toggled on/off per profile (Settings → Modules), and
profiles can be created/switched/deleted (Settings → Profiles, and from
the Dashboard module or the menu-bar icon). The data model
(`Profile.moduleOrder`, `Profile.defaultModule`,
`Profile.autoActivate{Start,End}Minute`) already supports drag-to-reorder,
a default-module choice, and time/weekday-based auto-switching — the
*engine* for scheduled auto-switching runs (`ProfileManager` checks every
60s), but the Settings UI to actually configure a schedule isn't built
yet in this pass. Multi-display is supported (a pill appears on every
screen when "show on external displays" is on); MacNotch works fully on
Macs with no physical notch at all, falling back to a pill under the menu
bar.

## Project layout

```
macnotch/
  Package.swift
  Sources/MacNotch/
    App/            Entry point, AppDelegate, shared AppEnvironment
    Modules/         ModuleKind (the ~25 cards), Profile, ProfileManager
    Notch/           Notch geometry detection, panel window, view model
    Views/           Container, collapsed/expanded, settings, hotkey UI
    Views/Modules/   One view per module
    Managers/        Every manager/connector — battery, shelf, clipboard,
                      EventKit, weather, wellbeing, notifications, AI
                      session watcher, Git/Jira/LLM connectors, archive/
                      image/eject/AirDrop, window snap, Bluetooth, system
                      stats, brightness, Keychain, login item, hotkey
  Resources/
    Info.plist       Used when packaging as a .app (see below)
  scripts/
    build-app.sh     Packages the built executable into MacNotch.app
```

## Building & running

```bash
open Package.swift   # opens directly in Xcode, or: xed .
swift run             # quick iteration loop
```

`swift run` launches as a raw executable — fine for development, but the
login item, a custom app icon, and a stable bundle identity only work
correctly once packaged as a real `.app`:

```bash
./scripts/build-app.sh release
open build/MacNotch.app
```

On first use, macOS will prompt for several permissions depending on which
modules you enable: Automation (Quick Actions' AppleScript), Calendar and
Reminders (Calendar & Reminders / To-Do List), Location (Weather),
Notifications (Wellbeing/Pomodoro alerts), and Accessibility (Window
Snap). Approve each once in System Settings → Privacy & Security.

## A note on private/undocumented APIs

Two things in this codebase talk to undocumented macOS internals, both
isolated to their own files and both fail soft (the rest of the app is
unaffected if either stops working in a future macOS release):

- `MediaRemoteBridge.swift` — universal Now Playing info, via Apple's
  private `MediaRemote.framework` (the same one Control Center itself
  uses).
- `BluetoothDeviceManager.swift` — per-device battery percentage, via an
  IOKit registry property.

Everything else — EventKit, IOBluetooth, IOKit power sources/display
brightness, Accessibility window control, Keychain, ServiceManagement,
NSSharingService, ImageIO, URLSession — is public, documented Apple API.

## Privacy

Almost everything in MacNotch is local-only: no analytics, no telemetry.
The exceptions, all opt-in and clearly scoped: Weather calls Open-Meteo
with your approximate coordinates; the Git/Jira/AI-Coding connectors call
the service you configure, using a token you provide, stored in Keychain;
LLM Translation sends the text you choose to translate to either OpenAI
(if you pick that provider) or your own local Ollama server. Clipboard
history is in-memory only and clears on quit. The file shelf lives in
`~/Library/Application Support/MacNotch/Shelf`.

## Roadmap

- Drag-to-reorder modules and a default-module picker in Settings UI (the
  data model already supports both)
- A schedule editor in Settings → Profiles for time/weekday auto-switching
  (the engine already runs; needs the UI)
- Live drag-to-edge window snapping with a preview overlay
- A system-wide brightness/volume HUD replacement (needs an Input
  Monitoring-gated key event tap)
- Low-battery alerts for Bluetooth accessories, not just the Mac itself
- Code-signed, notarized releases + Sparkle auto-update

## License

MIT — see [LICENSE](LICENSE).
