# Changelog

All notable changes to the EmojiWifi monorepo will be documented in this
file. Per-app history lives in `mac/CHANGELOG.md` and
`windows/CHANGELOG.md` (the Ubuntu CLI has no separate changelog).
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
versions are date-based (`YYYY.M.D`).

## [2027.1.2] — tag `v2027.1.2` — **Android hotfix: emoji SSIDs in the QR**

> ⚠️ The Android 2027.1.1 APK renders QR codes whose emoji network name is
> destroyed: scanning it gives an SSID made of literal `?` characters.
> Download 2027.1.2 instead.

### Fixed
- **Android: WIFI QR payloads now encode as UTF-8** — ZXing's `QRCodeWriter`
  defaults to ISO-8859-1, so every emoji in the SSID became a literal `?`
  when the QR was rendered (8 emojis in, 8 question marks out on the phone
  that scans it). The encode hints now pin `CHARACTER_SET = UTF-8`, and a
  new pure-JVM `QrCodesTest` round-trips the rendered QR matrix back through
  a ZXing decode — emoji SSID, curated/themed combinations, and ASCII all
  prove byte-identical. Found by installing the release APK on a device and
  decoding the on-screen QR.

## [2027.1.1] — tag `v2027.1.1`

### Added
- **Android: the fourth EmojiWifi app** — a Kotlin + Jetpack Compose MVP
  (`android/`) for phones on Android 8.0+: emoji network names from the
  shared 1,364-emoji catalog (combination / single / random-length styles,
  32-byte SSID budget enforced), 8–63-character passwords with per-class
  toggles (cryptographic RNG, symbol pool avoids the QR escape set), a
  scannable `WIFI:` QR code, offline camera scanning (CameraX + ZXing, no
  Play Services) that parses SSID and password back out, and a 50-entry
  history. The release workflow now ships `EmojiWifiAndroid_<tag>.apk` — a
  debug-signed, sideloadable APK — alongside the other platforms.
- **Android: shared-contract conformance** — the Kotlin QR payload port
  (`android/.../WiFiQRPayload.kt`, mirroring the Swift reference) passes the
  shared vectors in `core/vectors/wifi-payload.json`, and the Android unit
  suite validates the catalog (pool size, uniqueness, 32-byte budget,
  deterministic themed combos, asset drift). The catalog sync script now
  copies the catalog and combos into `android/app/src/main/assets/`, and CI
  runs an Android job (tests + debug APK) on every push.

## [2026.12.23] — tag `v2026.12.23`

### Changed
- **Docs: download-first READMEs** — the root and macOS READMEs now lead
  with the download button and install steps, before any feature story.
  Every release link is now absolute: relative `releases/latest` links
  render as broken blob paths on GitHub, and the root, macOS, and Windows
  READMEs all had them. The root page also documents the one-time
  "Open Anyway" notice Mac users see on first launch.

## [2026.12.13] — tag `v2026.12.13`

### Changed
- **Docs: license, copyright & footer** — added the standard Apache
  License 2.0 notice, copyright statement, and `Made with ❤️ in California`
  footer to the root, macOS, Windows, and Ubuntu READMEs.

## [2026.12.8] — tag `v2026.12.8` — **mac hotfix: startup crash**

> ⚠️ The mac downloads in 2026.12.6 and 2026.12.7 crash at launch
> (EXC_BREAKPOINT) due to an unloadable resource bundle produced by the
> release runners' newer SwiftPM. Download this release instead.

### Fixed
- **mac: startup crash in cloud-built downloads** — newer SwiftPM on the
  release runners ships resource bundles in a flat, Info.plist-less layout
  that `Bundle(path:)` cannot load, so `Bundle.module` hit its fatalError
  at launch (EXC_BREAKPOINT) and every downloaded 2026.12.6/2026.12.7 mac
  build crashed before the UI appeared. `build-app.sh` now normalizes the
  bundle to the loadable `Contents/Resources` layout and self-verifies it;
  CI and the release workflow gate on that layout; and a new
  `ResourceLocator` replaces direct `Bundle.module` access so a malformed
  bundle degrades to fallback data instead of crashing.

## [2026.12.7] — tag `v2026.12.7` (same-day follow-up to 2026.12.6)

### Added
- **mac: hand-edit the WiFi name and password** — pencil buttons on the
  network name and password cards open an editor: any SSID with live
  32-byte UTF-8 validation (an emoji costs ~4 bytes), and any password
  with a show/hide toggle, the 8–63-character rule, and a non-blocking
  caution when it contains the QR-escape set `\ ; , : "`. Saving updates
  the QR code immediately and lands in history with an "edited" badge.

### Changed
- **mac: generated passwords drop `: . , ;`** — parity with the Windows
  2026.10.24 fix (some phone readers display QR escape backslashes
  literally); both platforms now share the identical 22-symbol pool and a
  spec-conformance test pins it.

## [2026.12.6] — first unified release (tag `v2026.12.6`)

All three apps ship from one release page: `EmojiWifi.dmg`/`.zip` (macOS),
`EmojiWifiWindows_v2026.12.6_Clean.zip` (Windows), `emoji-wifi-cli_v2026.12.6.zip`
(Ubuntu) — each with a SHA-256 checksum.

## [Unreleased]

### Changed
- **Combined the three EmojiWifi repos** (`emoji-wifi-mac`,
  `emoji-wifi-windows`, `emoji-wifi-ubuntu`) into one monorepo with
  `git subtree`, preserving each repo's full commit history under `mac/`,
  `windows/`, and `ubuntu/`.
- The emoji catalog is now shared at `catalog/EmojiCatalog.json` with a
  sync/drift-check script (`catalog/tools/sync_catalog.py`); CI fails when
  per-app copies diverge.
- The Ubuntu CLI's curated singles list grew from 229 to the full
  1,364-emoji catalog, regenerated from `catalog/EmojiCatalog.json` in the
  CSV dialect its loader parses.
- New `core/` directory: the shared behavioral spec plus
  `vectors/wifi-payload.json`, a common test-vector set now consumed by both
  the Swift (`WiFiQRPayloadConformanceTests`) and C#
  (`WifiQrPayloadConformanceTests`) suites, keeping the two QR-payload
  implementations provably identical.
- Unified CI (catalog drift check + macOS/Windows/Ubuntu jobs) and a unified
  release workflow: one `v*` tag publishes all three artifacts to a single
  GitHub release. The per-app workflows were removed.
- Root README documents the monorepo layout, per-platform development, and
  the release process; per-app READMEs now cross-link with relative paths.
