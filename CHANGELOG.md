# Changelog

All notable changes to Wopener are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- `C` (or `⌘C`) in the picker copies the link and closes the picker.
- Opening an `.html`/`.xhtml` file (double-click, Open With) now shows the picker;
  several files are shown one after another.
- Per-profile tiles for more Chromium browsers (Opera GX, Helium, Thorium, Comet,
  Vivaldi Snapshot, Chrome for Testing, Whale, Yandex…) plus automatic detection of
  unknown Chromium forks.

- **Appearance** settings pane with a live preview (over your wallpaper or light,
  dark and vivid test backdrops), one-click presets (Crystal, Frost, Aurora, Sunset,
  Compact, Bold) and a "Try on Screen" demo. Customise glass (Clear, Frosted,
  Tinted + colour/strength), backdrop dim, corner radius, icon size, spacing,
  selection style (Fill, Ring, Lift), motion, picker location and which elements show.
- Edge padding and tile padding controls (tighten the space between the icons and
  the glass edge, not just between icons), and a configurable border (on/off, colour,
  width, opacity) that defaults to a white rim instead of the dark-looking glass edge.
- Screen shadow while the picker is open, with four styles (None, Dim, Vignette,
  Spotlight) and a strength slider; Vignette is the default.
- Lens highlight slider for the glass: a refraction-style bright edge and glint.
  (SwiftUI's Liquid Glass has no public refraction control, so this tunes the look.)

### Changed
- Picker redesigned: clear Liquid Glass by default with a much lighter backdrop dim
  (4 %, adjustable down to off), no glass-on-glass, concentric corners, a sliding
  selection highlight, and the browser name moved onto the glass.
- Picker look and layout options moved from General to the new Appearance pane.
- New default look: clear glass, Dim screen shadow at 23 %, 20 pt corners, 54 pt
  icons with no gap, 6 pt edge padding, no tile padding, light-grey 1.5 pt border at
  55 %, Lift highlight, Smooth motion, number hints and Save tile hidden. Settings
  you've already changed are kept; Reset to Defaults applies this look.
- Browser profiles are re-scanned each time the picker opens, so new profiles show
  up without restarting Wopener.

### Fixed
- Chrome profiles not appearing: profiles are now also found by scanning the
  browser's profile folders when `Local State` can't be read or parsed, duplicate
  installs of the same browser no longer collide, and Browsers ▸ Profile detection
  shows why each browser does or doesn't get per-profile tiles.
- Google Chrome's data folder is protected by macOS privacy controls; Wopener now
  detects this and the Browsers tab shows a Full Disk Access prompt (with shortcuts
  to System Settings and Finder) and rescans automatically when you return. A
  one-time alert at launch explains it too (with "Don't ask again"). Wopener now
  registers itself in the Full Disk Access list, so you only switch its toggle on
  instead of adding it with +.
- Browsers pane could go completely blank (when the Full Disk Access banner or
  the old Profile detection section appeared). The pane is now one scroll view with
  a fixed-height browser list, and the report is a fixed-size popover.
- `.html` files opened with Wopener launched the app but did nothing.
- Profile discovery now resolves the real home folder and logs why profiles are
  missing (Console / Xcode, category "Profiles").

## [1.1.2] - 2026-12-13

### Changed
- Open at login is now opt-in: it stays off until you turn it on in the
  General pane (or System Settings ▸ Login Items). First direct-DMG release
  to include this change.

### Website
- Per-page meta descriptions, Open Graph/Twitter tags, and schema.org
  structured data (SoftwareApplication, WebSite, FAQPage).

## [1.2.0] - 2026-07-06

### Added
- Wopener is now available on the Mac App Store:
  https://apps.apple.com/in/app/wopener/id6785099722?mt=12.

### Changed
- The sandboxed Mac App Store build does not support per-browser profiles;
  the direct DMG download continues to support per-browser profiles.

## [1.1.1] - 2026-07-01

### Changed
- Added sandboxed Mac App Store build config and Xcode scheme for
  alternate App Store distribution ("Wopener (Mac App Store)"
  scheme). The original Developer ID–signed build remains the default.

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

[1.2.0]: https://github.com/xkaper001/wopener/releases/tag/v1.2.0
[1.1.1]: https://github.com/xkaper001/wopener/releases/tag/v1.1.1
[1.1.0]: https://github.com/xkaper001/wopener/releases/tag/v1.1.0
[1.0.0]: https://github.com/xkaper001/wopener/releases/tag/v1.0.0
[0.1.0]: https://github.com/xkaper001/wopener/releases/tag/v0.1.0
