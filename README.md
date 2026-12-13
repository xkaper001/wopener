<div align="center">

# Wopener

**The Web Opener Apple Forgot.** 

<img src="docs/assets/banner.png" alt="Wopener" width="auto"/>

A macOS default-browser interceptor with a Liquid Glass picker. Set Wopener as your
system default browser, and every link click pops a centered glass picker so *you*
decide which real browser opens it — no rules to babysit, no routing memory to
second-guess.

[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/platform-macOS%2026%2B-lightgrey.svg)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-5-orange.svg)](https://swift.org)

</div>

---

## Why

macOS only lets you pick *one* default browser. If you use Chrome for work, Safari for
personal, and a private browser for the rest, every link is a wrong guess. Wopener
becomes the default, intercepts the click, and shows a picker instead of committing for
you.

<div align="center">

<img src="docs/assets/preview.png" alt="The Wopener picker over a link click" width="auto" />

</div>

## Features

- **Glass picker on every link** — a borderless full-screen overlay with a card of
  browser tiles, built on Apple's Liquid Glass (`.glassEffect`).
- **Keyboard-first** — `1`–`9` open that browser instantly, `←`/`→` move the selection,
  `↩` opens the highlighted one, `C` copies the link, `Esc` cancels.
- **Per-profile entries** — Chromium-family browsers (Chrome, Brave, Edge, Vivaldi,
  Opera, Helium, Thorium, Comet… and other Chromium forks, detected automatically) expand into one tile per profile, with the signed-in account photo as a badge.
- **Save for later** — press the save key (default `` ` ``) in the picker to stash a
  link in the **Saved** tab instead of opening it. Reopen the picker for it anytime.
- **Reorderable & toggleable browsers** — drag to set the number-key order; switch any
  browser off to hide it from the picker.
- **Make it yours** — the Appearance pane has a live preview, presets, and controls for
  glass (Clear, Frosted, Tinted), backdrop dim, corner radius, icon size, spacing,
  highlight style, motion, location (9 positions) and which elements show.
- **Copy the link** — press `C` (or `⌘C`), or tap the detached URL chip, to copy without opening anything.
- **Local HTML files too** — double-click an `.html` file (or use Open With ▸ Wopener) and
  the picker asks which browser should open it.
- **Lives in the menu bar** — Wopener runs as a background agent with no Dock icon. The
  menu-bar icon opens the window, sets the default browser, or quits. The main window
  only appears when you ask for it.
- **Opens at login** — enabled by default via `SMAppService`, so Wopener is ready to
  catch the first link after a restart. Toggle it off in the General tab or System
  Settings ▸ Login Items.
- **No routing memory by design** — Wopener never silently picks for you. The only
  persisted state is your browser order, toggles, saved links, and preferences.

## Requirements

- macOS 26.0 or later
- Xcode 26+ (to build from source)

## Install

### 1. Notarized direct DMG (recommended)

The latest release is the primary download:

**[Download Wopener from GitHub Releases](https://github.com/xkaper001/wopener/releases/latest)**

This build is notarized, supports per-browser profiles, and can enable launch-at-login.

> **Google Chrome profiles:** recent macOS versions protect Chrome's data folder. If
> Chrome shows as a single tile, give Wopener **Full Disk Access** (System Settings ▸
> Privacy & Security ▸ Full Disk Access). The Browsers tab shows a shortcut when this
> is needed. Wopener only reads profile names and account photos.

### 2. Mac App Store

Wopener is also available on the Mac App Store:

**[Get Wopener on the Mac App Store](https://apps.apple.com/in/app/wopener/id6785099722?mt=12)**

The App Store build is sandboxed and the easiest way to install, but **it does not support per-browser profiles** because sandboxing prevents it from reading other browsers' profiles.

### 3. Build from source

```sh
git clone https://github.com/xkaper001/wopener.git
cd wopener
xcodebuild -project Wopener.xcodeproj -scheme Wopener -configuration Debug build
```

Or open `Wopener.xcodeproj` in Xcode and run (⌘R).

### Set as default browser

1. Launch Wopener.
2. Go to the **Browsers** tab → **Set as Default Browser** (this surfaces the standard
   macOS confirmation dialog), *or* set it manually in **System Settings ▸ Desktop &
   Dock ▸ Default web browser → Wopener**.
3. Click any link — the picker appears.

## Sponsor Wopener

Wopener is free, open-source software released under Apache 2.0. The Apple Developer
Program and ongoing notarisation are funded by the community so the direct DMG stays
notarised and the Mac App Store build stays available.

- **[Become a sponsor on GitHub](https://github.com/sponsors/xkaper001)**
- **$10+ sponsors** get their name in `SPONSORS.md` and the About pane.
- **$99+** covers another year of notarised releases and App Store distribution.

Free ways to help are just as welcome:

- ⭐ **Star the repo** — visibility is fuel.
- 🐦 **Tell one person** who's tired of "open in the wrong browser."
- 🐛 **[Open an issue](https://github.com/xkaper001/wopener/issues)** with bugs, ideas, or feedback.

## Usage

| Action | How |
|--------|-----|
| Open a link in a browser | Click its tile, or press its number key (`1`–`9`) |
| Move selection | `←` / `→` |
| Open highlighted browser | `↩` |
| Cancel | `Esc`, or click the dimmed backdrop |
| Copy the link | `C` / `⌘C` (copies and closes), or click the URL chip |
| Save for later | Press the save key (default `` ` ``), or click the Save tile |

Manage everything from the main window's four tabs: **Saved**, **Browsers**,
**General**, **About**.

## Architecture

Swift 5, SwiftUI, `MainActor` default isolation. Unsandboxed background agent
(`LSUIElement`), Developer ID / direct distribution. All source lives in `Wopener/`; the
picker UI is **glass-first** (`GlassEffectContainer` + `.glassEffect`).

See **[`docs/architecture.md`](docs/architecture.md)** for the per-file breakdown, build
instructions, and gotchas.

## Sponsors

Wopener is sponsored by **Kimchi**, who funded the Apple Developer Program so notarised,
double-click-to-open releases can ship. Huge thanks. 💙

<p align="center">
  <a href="https://tr.ee/lpzVfB" aria-label="Kimchi">
    <img src="docs/assets/kimchi.png" alt="Kimchi" height="48" />
  </a>
</p>

Want your name here? [Become a sponsor →](https://github.com/sponsors/xkaper001)

## Contributing

Issues and pull requests are welcome — come tinker. ✨ By contributing you agree your
contributions are licensed under the project's Apache 2.0 license. Build + verification
notes live in [`docs/architecture.md`](docs/architecture.md).

## License

Licensed under the [Apache License 2.0](LICENSE). See [`NOTICE`](NOTICE) for attribution.

```
Copyright 2026 xkaper001
```

Made by [@xkaper](https://github.com/xkaper001).
