# emoji-wifi-cli 📶

An interactive command-line application for Ubuntu to instantly generate WiFi names (SSIDs) and passwords based on Emojis. Features an interactive terminal interface, QR code display, clipboard integration, network history, and auto-joining using `nmcli`.

This is an Ubuntu CLI port of [EmojiWifi (macOS)](../mac). It lives in the
same monorepo as the macOS and Windows apps, sharing their emoji catalog
(1,364 emojis) and behavioral spec — see [the repo root](../README.md).

![emoji-wifi-cli overview](infographic_overview.png)

![How emoji-wifi-cli works](infographic_how_it_works.png)

---

## ✨ Features

- **Emoji-Based SSIDs**: Generate WiFi names using random emojis, curated single emojis, or themed emoji combos (e.g., "Gaming Hub" 🎮🎵🎧).
- **Strong Passwords**: Generate WPA3-compliant passwords (8–63 characters, default 60) excluding easily confused or problematic characters like `:,;\`'.,/`.
- **In-Terminal QR Code**: Displays a scannable QR code directly in the terminal using Unicode blocks for easy mobile connection.
- **Clipboard Integration**: Instantly copy SSID or Password to clipboard (supports `xclip`, `xsel`, `wl-copy`, and `pbcopy`).
- **Persistent History**: Keeps a local log of up to 50 previously generated networks (stored in `~/.emoji_wifi_history.json`).
- **Auto-Join / Hotspot**: Uses `nmcli` to automatically spin up a local hotspot or connect to the generated network on Ubuntu.
- **QR Code Scanning**: Scan a WiFi QR code from a local image file (PNG/JPG) using `zxingcpp` and import it directly.

---

## 🚀 Getting Started

### Prerequisites

You need Python 3 installed. Install the required dependencies:

```bash
pip install -r requirements.txt
```

### Installation

1. Clone or download this folder.
2. Make the script executable:
   ```bash
   chmod +x emoji_wifi_cli.py
   ```

### Usage

Run the script interactively:
```bash
./emoji_wifi_cli.py
```

Follow the on-screen options to generate networks, view histories, copy credentials, or automatically set up your WiFi interface.

---

## 🛠️ Files

- `emoji_wifi_cli.py`: The main Python application script.
- `combos.csv`: Themed emoji-name combinations.
- `single.csv`: Curated single emojis and their descriptions.

---

## 📜 License

Copyright © 2026 [dparksports](https://github.com/dparksports)

Licensed under the [Apache License, Version 2.0](../LICENSE) (the "License");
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
