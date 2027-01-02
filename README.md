<div align="center">

<img src="mac/docs/app-icon.png" alt="EmojiWifi app icon" width="128"/>

# EmojiWifi

**WiFi names & passwords made entirely of emoji — one codebase, four native apps.**

Give your WiFi a personality: `🍕🚀🌌` instead of `FritzBox4711_5GHz`. Pick a fun
emoji name, get a strong password, share a scannable QR code. Free, offline,
open source.

<br>

**[⬇️ Download EmojiWifi for Mac](https://github.com/dparksports/emoji-wifi/releases/latest/download/EmojiWifi.dmg)**

macOS 13 or later · [zip instead](https://github.com/dparksports/emoji-wifi/releases/latest/download/EmojiWifi.zip) · [SHA-256 checksums](https://github.com/dparksports/emoji-wifi/releases) · [Windows, Ubuntu & Android downloads](https://github.com/dparksports/emoji-wifi/releases)

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black?logo=apple&logoColor=white)
![Android 8+](https://img.shields.io/badge/Android-8.0%2B-green?logo=android&logoColor=white)
![License](https://img.shields.io/badge/License-Apache%202.0-blue)

</div>

## Downloads

| | 🍎 [Mac](mac/) | 🪟 [Windows](windows/) | 🐧 [Ubuntu](ubuntu/) | 🤖 [Android](android/) |
|---|---|---|---|---|
| **App** | SwiftUI (camera scan, auto-join) | WPF (.NET 8, self-contained exe) | Terminal CLI (`nmcli` auto-join) | Jetpack Compose (Kotlin, camera scan) |
| **Download** | [.dmg](https://github.com/dparksports/emoji-wifi/releases/latest/download/EmojiWifi.dmg) · [.zip](https://github.com/dparksports/emoji-wifi/releases/latest/download/EmojiWifi.zip) | [Releases page](https://github.com/dparksports/emoji-wifi/releases) | [Releases page](https://github.com/dparksports/emoji-wifi/releases) | [Releases page](https://github.com/dparksports/emoji-wifi/releases) |

The Windows, Ubuntu, and Android files carry the version in their names, so
they live on the [Releases page](https://github.com/dparksports/emoji-wifi/releases)
— next to a SHA-256 checksum for every file.

## Install on Mac

1. **[Download EmojiWifi.dmg](https://github.com/dparksports/emoji-wifi/releases/latest/download/EmojiWifi.dmg)**,
   open it, and drag **EmojiWifi.app** into your **Applications** folder.
2. **First launch:** the app is ad-hoc signed, so macOS shows a one-time
   security notice. Choose **System Settings → Privacy & Security → Open
   Anyway** — you only do this once. [Why this happens](mac/README.md#install).
3. Generate away. The camera scanner asks for camera permission on first use.

> Link didn't work? Every release is on the
> [Releases page](https://github.com/dparksports/emoji-wifi/releases) — grab
> the file for your platform there.

## What is EmojiWifi?

EmojiWifi turns your WiFi network into something worth reading. The app
generates an emoji-only network name and a strong random password, renders a
scannable QR code, and can even join the network for you. It also reads WiFi
QR codes back: scan one with your camera (Mac) or import an image (all
platforms), and EmojiWifi parses it into SSID and password instantly.

<img src="mac/docs/hero.svg" alt="EmojiWifi hero — easy emoji Wi-Fi names, strong passwords, and scannable QR codes" width="880"/>

<br><br>

<img src="mac/docs/features.svg" alt="EmojiWifi highlights — effortless to use, smooth 120Hz native graphics engine, optimized memory, and offline privacy" width="880"/>

## Why Native & Fast

- **Effortless workflow** — pick from 1,364 curated emojis, generate an 8–63 character WPA3 password, and share or scan a QR code in seconds.
- **Smooth rendering engine** — hardware-accelerated SwiftUI & Core Image on Mac, WPF on Windows, Jetpack Compose on Android, and Unicode block QR rendering in the terminal CLI.
- **Optimized memory footprint** — pure compiled native apps with virtualized emoji grids and zero browser-runtime or Electron overhead.

## Why one repo

All four apps share the same emoji catalog and the same behavioral spec, so
they live together and ship together from one release page:

- **`catalog/`** — the canonical emoji catalog (`EmojiCatalog.json`, 1,364
  emojis filtered from Unicode's official `emoji-test.txt` for reliable
  rendering: no flags, skin tones, or ZWJ sequences) plus the curated
  `combos.csv`. `catalog/tools/sync_catalog.py` copies it into each app's
  expected location and CI fails when a copy drifts.
- **`core/`** — the behavioral contract: `spec.md` (QR payload escaping,
  SSID/password rules) and `vectors/wifi-payload.json`, a shared test-vector
  set that the Swift, C#, and any future implementations must all pass.
- **`mac/`**, **`windows/`**, **`ubuntu/`**, **`android/`** — the native
  apps, each with its own README, tests, and build tooling.

Each app keeps its platform-native feel — SwiftUI, WPF, terminal, and
Jetpack Compose — while the data and logic they share stay provably
identical.

## Development

```bash
git clone https://github.com/dparksports/emoji-wifi.git
cd emoji-wifi
```

| App | Test | Build |
|---|---|---|
| 🍎 Mac | `cd mac && swift test` | `cd mac && ./build-app.sh` |
| 🪟 Windows | `dotnet test windows/EmojiWifiWindows.sln` | `dotnet publish windows/EmojiWifiWindows.csproj -c Release -r win-x64 --self-contained -p:PublishSingleFile=true` |
| 🐧 Ubuntu | `python3 -m py_compile ubuntu/emoji_wifi_cli.py` | run `python3 ubuntu/emoji_wifi_cli.py` (needs `pip install -r ubuntu/requirements.txt`) |
| 🤖 Android | `cd android && ./gradlew test` | `cd android && ./gradlew assembleRelease` (JDK 17 + Android SDK 35; see [android/README.md](android/README.md)) |

**Changing the emoji catalog:** edit `catalog/`, then run
`python3 -I catalog/tools/sync_catalog.py` to refresh every app copy — commit
them together. To regenerate from Unicode data:
`python3 -I catalog/tools/generate_emoji_catalog.py`. CI enforces consistency
(`--check`), runs each platform's tests (including the shared QR-payload
vectors), and builds all three artifacts.

**Changing QR payload or password behavior:** update `core/spec.md` and add a
case to `core/vectors/wifi-payload.json` — both the Swift and C# suites
consume the same file, so one vector change validates every platform.

## Releases

Tag a commit with `v*` and GitHub Actions builds and attaches all four
platforms' artifacts to a single release: `EmojiWifi.zip`/`.dmg` (macOS),
`EmojiWifiWindows_<tag>_Clean.zip` (Windows), `emoji-wifi-cli_<tag>.zip`
(Ubuntu), and `EmojiWifiAndroid_<tag>.apk` (Android), each with a SHA-256
checksum.

---

Copyright © 2026 Dan Park.
Released under the [Apache License 2.0](LICENSE).
Made with ❤️ in California.
