# EmojiWifi for Android

**WiFi names & passwords made entirely of emoji — Kotlin + Jetpack Compose.**

Give your WiFi a personality: `🍕🚀🌌` instead of `FritzBox4711_5GHz`. Pick a
fun emoji name, get a strong password, share a scannable QR code — and scan
WiFi QR codes with the camera to read SSID and password back out. Free,
offline, open source.

## Download

Grab `EmojiWifiAndroid_<version>.apk` from the
[Releases page](https://github.com/dparksports/emoji-wifi/releases) — next to
a SHA-256 checksum for every file. The APK is debug-signed for sideloading:
install it and confirm the one-time "install unknown apps" notice Android
asks for. Requires Android 8.0 (API 26) or later.

## What it does

- **Generate** — curated emoji combinations, single emoji, or random-length
  names from the shared 1,364-emoji catalog (32-byte SSID budget enforced
  live). Strong 8–63 character passwords with per-class toggles, generated
  with a cryptographic RNG and a symbol pool that avoids the QR escape set.
- **QR** — a scannable `WIFI:` QR code follows your name and password; copy
  or share the payload with one tap.
- **Scan** — point the camera at any WiFi QR code; EmojiWifi parses it into
  SSID and password instantly (decoded fully offline, no Play Services).
- **History** — the last 50 generated/scanned networks, persisted locally.

## Shared catalog & spec

Like every app in this monorepo, Android consumes the canonical catalog
(`catalog/EmojiCatalog.json`, synced byte-for-byte into
`app/src/main/assets/` by `catalog/tools/sync_catalog.py` — CI fails on
drift) and proves its QR payload implementation against the shared vectors in
`core/vectors/wifi-payload.json` (see `core/spec.md`). The Kotlin port lives
in `WiFiQRPayload.kt`, mirroring `mac/Sources/EmojiWifi/WiFiQRPayload.swift`.

## Development

Requires JDK 17 and an Android SDK (platform 35, build-tools 35). Point
`local.properties` (or `ANDROID_HOME`) at your SDK, then from the repo root:

```bash
cd android
./gradlew test            # unit tests — includes the shared core/vectors
./gradlew assembleDebug   # debug APK at app/build/outputs/apk/debug/
./gradlew assembleRelease # debug-signed release APK (what releases ship)
```

The vectors test resolves `core/vectors/` by walking up from the module
directory — run from within the monorepo checkout.

After changing `catalog/`, run
`python3 -I catalog/tools/sync_catalog.py` from the repo root to refresh the
Android assets together with the other apps' copies.

## Roadmap

- Emoji picker grid (browse/search the full catalog, like the mac app)
- Localization extraction (user-facing strings currently live in code)
- Adaptive launcher icon
- Play Store AAB (`release.yml` has the commented TODO — needs a Play
  developer account)

---
Copyright © 2026 Dan Park. Released under the [Apache License 2.0](../LICENSE).
