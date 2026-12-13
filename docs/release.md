# Release & distribution

Wopener ships through two independent pipelines:

| Channel | Engine | Config | Trigger |
| --- | --- | --- | --- |
| Notarized DMG → GitHub release | GitHub Actions | `.github/workflows/release.yml` | push a `v*` tag |
| Homebrew cask bump | GitHub Actions | `.github/workflows/brew-bump.yml` | called by `release.yml` |
| Mac App Store (sandboxed, profile-less) | Xcode Cloud | App Store Connect UI + `ci_scripts/` | tag matching `v*` (in UI) |

The split is deliberate: Xcode Cloud's Archive action only exports to App Store
Connect, so notarized **Developer ID** builds for direct download are done in
GitHub Actions, which is the well-trodden path for this.

---

## ⚠️ Sandbox blocker — profiles cannot survive the App Store (read first)

Wopener ships **unsandboxed** (`ENABLE_APP_SANDBOX = NO` in both `project.pbxproj`
configs, matching `CLAUDE.md` and the CI archive). This is deliberate and
permanent for the Direct/Developer ID build — notarization needs only **Hardened
Runtime** (already `YES`), not the sandbox.

TestFlight and the Mac App Store, however, both require **App Sandbox ON**. Under
the sandbox, per-browser **profiles cannot work — and there is no workaround**:

- **Discovery is blocked.** `ProfileStore` reads each browser's
  `~/Library/Application Support/<browser>/Local State`. The sandbox redirects the
  home dir into Wopener's container and blocks cross-app reads, so the read fails
  and no profiles are found. (Restorable only via an `NSOpenPanel` folder grant +
  app-scope security-scoped bookmark *per browser* — and that still leaves the next
  problem unsolved.)
- **Launch is blocked, by Apple, explicitly.** Launching a profile means passing
  `--profile-directory=` to the browser. `BrowserManager.open` does this via
  `Process()` exec, which the sandbox forbids; the only sandbox-legal alternative,
  `NSWorkspace.OpenConfiguration.arguments`, is **ignored for sandboxed callers** —
  Apple's own docs say so:
  <https://developer.apple.com/documentation/appkit/nsworkspace/openconfiguration/arguments>
  ("If the calling process is sandboxed, the system ignores the value of the
  arguments property."). No entitlement, AppleScript, or URL-scheme path restores
  it. A sandboxed build could at best *show* profile tiles that open the wrong
  profile — strictly worse than hiding them.

**Conclusion:** profiles ⟹ unsandboxed ⟹ Direct only. The whole category agrees —
Browserino, Velja, Browserosaurus all ship unsandboxed via GitHub releases +
Homebrew, none on the Mac App Store. **Any MAS build must compile profiles out
entirely** (see "Future: profile-less MAS build" below). The core URL-interceptor
itself (`kAEGetURL` handler + `NSWorkspace.open` of other browsers) is
sandbox-legal but carries App Review risk for an `LSUIElement` agent — precedent
exists (Velja), but acceptance is not guaranteed.

---

## 1. Notarized GitHub release (GitHub Actions)

### One-time setup

Add these as repository secrets (Settings ▸ Secrets and variables ▸ Actions):

| Secret | How to produce it |
| --- | --- |
| `DEVELOPER_ID_CERT_P12_BASE64` | In Keychain Access, export your **Developer ID Application** cert + private key as `cert.p12`. Then: `base64 -i cert.p12 \| pbcopy` |
| `DEVELOPER_ID_CERT_PASSWORD` | The password you set when exporting the `.p12` |
| `KEYCHAIN_PASSWORD` | Any throwaway string (locks the ephemeral CI keychain) |
| `AC_API_KEY_ID` | App Store Connect ▸ Users and Access ▸ Integrations ▸ App Store Connect API ▸ create a **Team Key** (Developer role is enough for notarytool). The Key ID is shown in the list. |
| `AC_API_ISSUER_ID` | Shown at the top of that same API keys page |
| `AC_API_KEY_P8_BASE64` | Download the `AuthKey_XXXX.p8` (downloadable once). Then: `base64 -i AuthKey_XXXX.p8 \| pbcopy` |

> If you have no Developer ID Application cert yet: Xcode ▸ Settings ▸ Accounts ▸
> Manage Certificates ▸ + ▸ Developer ID Application. Or create it on the Apple
> Developer portal.

### Cutting a release

```sh
# bump MARKETING_VERSION in the project / CHANGELOG first, commit, then:
git tag v1.2.0
git push origin v1.2.0
```

The workflow then: imports the cert into an ephemeral keychain → archives with
Developer ID + hardened runtime → exports via `ExportOptions.plist` → builds a
DMG → notarizes with `notarytool --wait` → staples → publishes the GitHub
release with auto-generated notes. The version comes from the tag (`v1.2.0` →
`1.2.0`); the build number is the workflow run number.

Re-run manually from the Actions tab via **Run workflow** (provide the tag).

### Pre-release smoke test (no test target — do this before tagging)

Build the **Wopener** scheme (not Wopener-MAS) in Release, install to
`/Applications`, set it as default browser, then check:

- [ ] Clicking a link shows the picker; `1`–`9`, `←`/`→`, `↩`, `Esc` work.
- [ ] `C` / `⌘C` copies the link and closes; clicking the chip copies and stays.
- [ ] Save key stashes the link; it appears in **Saved** and reopens the picker.
- [ ] Double-clicking an `.html` file shows the picker and opens in the choice.
- [ ] Chromium profile tiles appear and open in the right profile.
- [ ] Chrome: without Full Disk Access the alert + Browsers banner appear and
      Wopener is already listed in Full Disk Access; after enabling + relaunch,
      Chrome profile tiles appear.
- [ ] Browsers tab renders (with and without the banner); drag-reorder + toggles.
- [ ] Appearance tab: preview updates live, presets, Reset to Defaults, Try on Screen.
- [ ] Link-triggered cold launch does **not** show the main window.
- [ ] Repeat the picker checks on each supported macOS (26 and 27), including the
      macOS 27 Liquid Glass transparency slider at default and maximum.

### Verifying locally

```sh
spctl -a -vvv -t install /Volumes/Wopener/Wopener.app   # after mounting the DMG
xcrun stapler validate Wopener-1.2.0.dmg
```

---

## 2. Homebrew cask (own tap)

### One-time setup

Repo **`xkaper001/homebrew-tap`** (public) and `Casks/wopener.rb` already exist.
The only outstanding step:

1. Create a fine-grained PAT with **contents: read/write** scoped to
   `xkaper001/homebrew-tap`, and add it to *this* repo's secrets as
   `HOMEBREW_TAP_TOKEN`. (Without it, the bump job fails at checkout.)

`packaging/homebrew/wopener.rb` is the local template/reference for that cask.

### How it runs

`brew-bump.yml` is a **reusable workflow** (`workflow_call`). `release.yml` calls
it as a dependent `bump-brew` job (`needs: release`, `secrets: inherit`) once the
release is published. It downloads the DMG (with retry), computes its `sha256`,
rewrites `version` + `sha256` in the tap's `Casks/wopener.rb`, and pushes. Users
then:

```sh
brew install --cask xkaper001/tap/wopener
brew upgrade --cask wopener
```

> It is wired as a direct job call, **not** via the `release: published` event —
> `action-gh-release` publishes with `GITHUB_TOKEN`, and events from that token do
> not trigger other workflows.

Run it standalone from the Actions tab (**Run workflow** → version) to backfill or
repair a bump for an existing release.

---

## 3. Xcode Cloud → Mac App Store

The Xcode Cloud → Mac App Store pipeline is **active**. The sandboxed,
profile-less MAS build is **live on the App Store**:
<https://apps.apple.com/in/app/wopener/id6785099722?mt=12>.

A MAS build is **profile-less by necessity** (see the sandbox blocker above).

### Profile-less MAS build (dual-target recipe)

Keep one codebase, add a second target so the Direct build stays unsandboxed with
profiles and the MAS build is sandboxed with profiles compiled out:

1. In Xcode, **Duplicate** the `Wopener` target → name it `Wopener MAS`. Confirm it
   reuses the existing `PBXFileSystemSynchronizedRootGroup` (`Wopener/`) — every
   `.swift` then compiles into both targets with no file duplication.
2. Ensure a **second `Info.plist` exception set** is wired for the MAS target on
   that synced group (`membershipExceptions = (Info.plist)`), or `Info.plist` gets
   bundled as a resource in the MAS app.
3. On the MAS target (both configs): `ENABLE_APP_SANDBOX = YES`,
   `SWIFT_ACTIVE_COMPILATION_CONDITIONS = "MAS $(inherited)"`,
   `REGISTER_APP_GROUPS = NO` (the auto-generated `application-groups` entitlement
   otherwise demands an app-group-entitled provisioning profile you don't use).
   Keep `ENABLE_HARDENED_RUNTIME = YES` and the bundle id.
4. Gate all profile code with `#if !MAS … #endif`:
   - `ProfileStore.swift`, `ProfileBadgeView.swift` — wrap the whole file.
   - `BrowserManager.swift` — the `Browser.profile` field; in `refresh()`, an
     `#if MAS` branch appends the plain browser (no `profile:` arg) vs the existing
     profile-expansion `#else`; the `Process()` profile branch in `open()` (MAS
     falls straight through to `fallbackOpen` / `NSWorkspace`).
   - `BrowserPickerView.swift`, `BrowsersPane.swift` — the `ProfileBadge` overlays.
5. Give the MAS target its own shared scheme; point Xcode Cloud at **that** scheme,
   leave `release.yml` on the Direct `Wopener` scheme.

Verify the MAS product has the sandbox entitlement and **no** profile strings:
`strings -a …/Contents/MacOS/Wopener | grep -i -e profile-directory -e info_cache -e "Local State"` returns nothing.

### Wiring the pipeline

The pipeline is configured as follows:

### Prerequisites

- A **shared scheme** — already added at
  `Wopener.xcodeproj/xcshareddata/xcschemes/Wopener.xcscheme` (Xcode Cloud
  cannot see unshared schemes).
- An **app record** in App Store Connect for `dev.xkaper.Wopener` (macOS).
- The `ci_scripts/ci_pre_xcodebuild.sh` build-number stamp (already added) so
  every upload gets a unique build number from `CI_BUILD_NUMBER`.

### Creating the workflow

1. Xcode ▸ Product ▸ Xcode Cloud ▸ Create Workflow (or App Store Connect ▸ your
   app ▸ Xcode Cloud). Grant access to the `xkaper001/wopener` repo.
2. **Archive** action, scheme **Wopener**, configuration **Release**, platform
   **macOS**.
3. Start condition: tag matching `v*` (mirror the GitHub release), or a branch.
4. Post action: **App Store** (the build is distributed directly to the Mac App Store).
5. Xcode Cloud manages App Store signing automatically — no certs to upload for
   this pipeline (unlike the Developer ID GitHub Actions path).

### Mac App Store specifics (when promoting from TestFlight)

- App Sandbox must be ON with the right entitlements (see blocker).
- Provide App Store metadata, screenshots, privacy details in App Store Connect.
- The MAS build is a separate product from the Developer ID DMG; both can ship
  the same version.

---

## Secret inventory (quick reference)

GitHub Actions (this repo):

- `DEVELOPER_ID_CERT_P12_BASE64`, `DEVELOPER_ID_CERT_PASSWORD`, `KEYCHAIN_PASSWORD`
- `AC_API_KEY_ID`, `AC_API_ISSUER_ID`, `AC_API_KEY_P8_BASE64`
- `HOMEBREW_TAP_TOKEN`

Xcode Cloud: none (App Store signing is managed by Apple).
