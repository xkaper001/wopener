# Changelog

All notable changes to Wopener are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.2.0] - 2026-12-13

### Added
- **Appearance tab** to make the picker yours, with a live preview over your own
  wallpaper (or light, dark and vivid test backdrops), a "Try on Screen" demo and
  six presets (Crystal, Frost, Aurora, Sunset, Compact, Bold). Customise:
  - glass: Clear, Frosted or Tinted (any colour and strength), plus a lens
    highlight for extra depth;
  - screen shadow while the picker is open: None, Dim, Vignette or Spotlight, with
    a strength slider;
  - corner radius, icon size, icon gap, edge padding and tile padding;
  - border: on/off, colour, width and opacity;
  - highlight style (Fill, Ring, Lift) and motion (Bouncy, Smooth, None);
  - location on screen and which elements show (link chip, browser name, number
    hints, Save tile).
- Press `C` (or `⌘C`) in the picker to copy the link and close it.
- Open `.html` / `.xhtml` files with Wopener (double-click or Open With) and the
  picker asks which browser to use. Several files are shown one after another.
- Profile tiles for more Chromium browsers — Opera GX, Helium, Thorium, Comet,
  Vivaldi Snapshot, Chrome for Testing, Whale, Yandex and others — plus automatic
  detection of other Chromium-based browsers.
- Browsers ▸ **Profile detection…** explains why each browser does or doesn't get
  profile tiles, with Rescan and Copy Report.

### Changed
- New default look: clear glass, a light 23 % screen dim, tighter 20 pt card with
  54 pt icons, a subtle light border, Lift highlight and Smooth motion. Number hints
  and the Save tile are hidden by default (their keys still work). Settings you've
  changed before are kept; **Reset to Defaults** applies the new look.
- Picker look and layout settings moved from General to the new Appearance tab.
- Profiles are re-scanned every time the picker opens, so new profiles appear
  without restarting Wopener.
- Open at login is now opt-in: it stays off until you turn it on in the General
  tab (or System Settings ▸ Login Items).

### Fixed
- **Google Chrome profiles** on recent macOS: Chrome's data is protected by macOS
  privacy controls. Wopener now detects this, adds itself to System Settings ▸
  Privacy & Security ▸ Full Disk Access so you only flip its toggle, and guides you
  there from a one-time alert and a banner in the Browsers tab.
- Profiles are still found when a browser's `Local State` can't be read, and
  duplicate installs of the same browser no longer collide.
- `.html` files opened with Wopener launched the app but did nothing.

### Notes
- The Mac App Store build is sandboxed and still has no per-browser profiles; the
  profile and Full Disk Access items above apply to the direct download.

### Website
- Per-page meta descriptions, Open Graph/Twitter tags, and schema.org
  structured data (SoftwareApplication, WebSite, FAQPage).

## [1.1.1] - 2026-07-01

### Added
- Wopener is now available on the Mac App Store:
  https://apps.apple.com/in/app/wopener/id6785099722?mt=12.

### Changed
- Added sandboxed Mac App Store build config and Xcode scheme for
  alternate App Store distribution ("Wopener (Mac App Store)"
  scheme). The original Developer ID–signed build remains the default.
- The sandboxed Mac App Store build does not support per-browser profiles;
  the direct DMG download continues to support per-browser profiles.

## [1.1.0] - 2026-06-28

### Changed
- Releases are now Developer ID-signed, notarized, and stapled — no more
  Gatekeeper "unidentified developer" warning on first launch.
- App ships unsandboxed (Developer ID distribution), ensuring reliable link
  interception and per-profile Chromium launches.

### Added
- Automated notarized-release pipeline (signed archive → notarize → DMG →
  GitHub release) and dormant Homebrew-cask bump workflow.
- Animated "built with kimchi" chip and Product Hunt badge in the website footer.
- Architecture docs (`docs/architecture.md`), changelog, and expanded README.

## [1.0.0] - 2026-06-18

First stable release.

### Added
- Liquid Glass browser picker shown on every intercepted `http`/`https` link.
- Browser discovery via `NSWorkspace`, A→Z sort, custom drag-reorder, and
  per-browser enable toggles (Browsers pane).
- Per-profile launch for Chromium-family browsers, with signed-in account
  photo/monogram badges.
- "Save for later": stash a link instead of opening; reopen from the Saved pane.
- Keyboard control in the picker: `1`–`9` open, `←`/`→` select, `↩` open
  selected, `Esc` cancel, rebindable save key (default `` ` ``).
- General pane preferences: number hints, URL chip position, picker location.
- Menu-bar status item entry point; background agent (`LSUIElement`) with no
  Dock icon.
- Open-at-login via `SMAppService`, toggleable in the General pane.
- Set-as-default-browser flow and status in the Browsers pane.
- Download tracking on the website via thank-you page + analytics beacon.

## [0.1.0] - 2026-06-16

Initial release.

[Unreleased]: https://github.com/xkaper001/wopener/compare/v1.2.0...HEAD
[1.2.0]: https://github.com/xkaper001/wopener/releases/tag/v1.2.0
[1.1.1]: https://github.com/xkaper001/wopener/releases/tag/v1.1.1
[1.1.0]: https://github.com/xkaper001/wopener/releases/tag/v1.1.0
[1.0.0]: https://github.com/xkaper001/wopener/releases/tag/v1.0.0
[0.1.0]: https://github.com/xkaper001/wopener/releases/tag/v0.1.0
