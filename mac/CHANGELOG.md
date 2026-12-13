# Changelog

EmojiWifi for Mac switched to date-based versions (matching the Windows
app) with this release. Earlier versions used semver: 2.0.0 → 2.1.1.

## 2026.12.13

### Changed

- Updated `README.md` with the Apache License 2.0 notice, copyright
  statement, and `Made with ❤️ in California` footer.

## 2026.12.8

### Fixed

- **Startup crash (EXC_BREAKPOINT) when launching downloaded builds** —
  newer SwiftPM toolchains (GitHub's macOS runners) emit resource bundles
  in a flat layout: files at the bundle root with no `Contents/Info.plist`.
  `Bundle(path:)` can't load such a bundle, so the generated `Bundle.module`
  accessor exhausted its candidates and hit `fatalError` before the UI
  ever appeared — every cloud-built 2026.12.6/2026.12.7 download was
  dead on arrival. Three-layer fix:
  1. `build-app.sh` now normalizes flat bundles to the loadable
     `Contents/Resources` layout (and fails loudly if the bundle is
     missing entirely), then self-verifies before signing;
  2. CI and the release workflow gate on the normalized layout;
  3. resource loading goes through a new `ResourceLocator` that never
     touches the crash-prone generated accessor — a missing or malformed
     bundle now degrades to the built-in fallback datasets instead of
     crashing (verified: app launches and runs with the bundle removed
     entirely).

## 2026.12.7

### Added

- **Edit the name and password by hand** — pencil buttons on the network
  name and password cards open an editor: type any WiFi name (live 32-byte
  SSID validation — an emoji costs ~4 bytes) or your own password
  (show/hide toggle, 8–63-character rule, and a caution when it contains
  the QR-escape set `\ ; , : "`). Saving updates the QR code immediately
  and lands in history with an "edited" badge. Windows-parity with its
  "Change WiFi Name" popup, plus password hand-entry neither app had.

### Changed

- Generated passwords no longer contain `: . , ;` — parity with the Windows
  2026.10.24 fix, since some phone readers display the QR payload's escape
  backslashes literally. Typed passwords are unaffected and still
  round-trip through QR import correctly.
- Sidebar version label now matches the built bundle version.

## 2026.10.19

### Fixed

- **WiFi QR payloads now escape `\ ; , : "` in SSIDs and passwords** (port of
  the Windows v1.4.3 fix). Strong passwords containing those characters no
  longer produce broken QR codes, and scanned codes round-trip exactly.
- Scanned/imported QR codes are passed through verbatim instead of being
  re-serialized, which previously corrupted SSIDs/passwords with special
  characters.
- Passwords are generated with a cryptographically secure RNG, guaranteed to
  include at least one character from every selected class, with length
  clamped to 8–63.

### Added

- **Emoji pool grew from 533 to 1,364** — the Unicode 14.0 catalog shared
  with the Windows app (no flags or skin-tone variants, which render as
  broken boxes on some devices).
- **Emoji Picker tab**: browse all 1,364 emojis by category, search by name
  ("pizza" → 🍕), see emojis you've already used dimmed, hide them entirely,
  and tap out a custom name with a live 32-byte SSID limit.
- **"Skip emojis I've already used"** when generating random names (on by
  default).
- **Auto-generated themed combinations** per category, deterministic across
  launches and machines (same list as the Windows app's generator approach).
- History capped at 50 entries (parity with Windows).
- Test suite: QR payload escaping/round-trips, password guarantees, catalog
  integrity, used-emoji tracking, history persistence.
- CI (tests + app-bundle build check on every push/PR) and a release
  workflow that attaches **DMG + zip + SHA-256 checksums** to tagged
  releases.
- Issue templates, SUPPORT.md, SECURITY.md, this changelog.

### Changed

- Versioning switched from semver (2.1.1) to date-based (2026.10.19) to
  match the Windows app.
- Honest install notes: the app is ad-hoc signed, so macOS shows an
  "Apple cannot check it" notice on first launch — the README now documents
  exactly how to open it instead of claiming no warning. Notarization is on
  the roadmap.

### Removed

- Stray build artifacts and legacy prototype files committed to the repo
  (old single-file app, Python prototypes, stale CSV copies).

## 2.1.1 — 2026-09-23

- Maintenance release.

## 2.1.0 — 2026-03-11

- Standard app activation policy.

## 2.0.0 — 2026-02-23

- SwiftUI rewrite: generate, scan (camera + import), auto join, history.
