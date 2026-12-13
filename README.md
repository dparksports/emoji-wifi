<div align="center">

# EmojiWifi 📶

**WiFi names & passwords made entirely of emoji — one codebase, three native apps.**

Give your WiFi a personality: `🍕🚀🌌` instead of `FritzBox4711_5GHz`. Pick a fun
emoji name, get a strong password, share a scannable QR code. Free, offline,
open source.

| | 🍎 [Mac](mac/) | 🪟 [Windows](windows/) | 🐧 [Ubuntu](ubuntu/) |
|---|---|---|---|
| **UI** | SwiftUI (menu bar, camera scan, auto-join) | WPF (.NET 8, self-contained exe) | Terminal CLI (`nmcli` auto-join) |
| **Emoji pool** | 1,364 | 1,364 | 1,364 |
| **Download** | [latest release](releases/latest) | [latest release](releases/latest) | [latest release](releases/latest) |

</div>

---

## Why one repo

All three apps share the same emoji catalog and the same behavioral spec, so
they live together and ship together from one release page:

- **`catalog/`** — the canonical emoji catalog (`EmojiCatalog.json`, 1,364
  emojis filtered from Unicode's official `emoji-test.txt` for reliable
  rendering: no flags, skin tones, or ZWJ sequences) plus the curated
  `combos.csv`. `catalog/tools/sync_catalog.py` copies it into each app's
  expected location and CI fails when a copy drifts.
- **`core/`** — the behavioral contract: `spec.md` (QR payload escaping,
  SSID/password rules) and `vectors/wifi-payload.json`, a shared test-vector
  set that the Swift, C#, and any future implementations must all pass.
- **`mac/`**, **`windows/`**, **`ubuntu/`** — the native apps, each with its
  own README, tests, and build tooling.

Each app keeps its platform-native feel — SwiftUI, WPF, and terminal — while
the data and logic they share stay provably identical.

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

Tag a commit with `v*` and GitHub Actions builds and attaches all three
artifacts to a single release: `EmojiWifi.zip`/`.dmg` (macOS),
`EmojiWifiWindows_<tag>_Clean.zip` (Windows), and `emoji-wifi-cli_<tag>.zip`
(Ubuntu), each with a SHA-256 checksum.

## License

Copyright © 2026 [dparksports](https://github.com/dparksports)

Licensed under the [Apache License, Version 2.0](LICENSE) (the "License");
you may not use this project except in compliance with the License. You may
obtain a copy of the License at
[https://www.apache.org/licenses/LICENSE-2.0](https://www.apache.org/licenses/LICENSE-2.0).

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.

---

<div align="center">

Made with ❤️ in California

</div>
