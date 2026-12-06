# EmojiWifi — shared behavioral spec

This directory is the single source of truth for behavior that every app in
the monorepo must implement identically. The native UIs are separate
(SwiftUI / WPF / terminal), but everything below is pinned by the shared
test vectors in `vectors/` and enforced per platform by CI.

## Wi-Fi QR payload (`vectors/wifi-payload.json`)

Per the [Wi-Fi Network Config format](https://github.com/zxing/zxing/wiki/Wi-Fi-Network-Config-Format):

- Payload shape: `WIFI:T:<auth>;S:<ssid>;P:<password>;H:<hidden>;`
- Inside the SSID and password, the characters `\ ; , : "` are
  backslash-escaped on build; fields are separated by *unescaped*
  semicolons. Without this, phones mis-parse passwords containing those
  characters (some readers show literal escapes like `pa\;ss`).
- Parsing walks fields left to right, honoring backslash escapes; keys are
  single letters (`S` ssid, `P` password; `T`/`H`/unknown keys are ignored).
  A payload not starting with `WIFI:` yields nulls. A trailing lone
  backslash is kept verbatim.
- Generated passwords must never contain `\ ; , : "` so that readers which
  don't unescape still display the exact password (entropy cost < 1%).
- Reference implementations: `mac/Sources/EmojiWifi/WiFiQRPayload.swift`,
  `windows/Services/WifiQrPayload.cs`. Any new platform implements the same
  and proves it against the shared vectors.

## Emoji catalog

- `catalog/EmojiCatalog.json` is canonical: `{Emoji, Name, Category,
  SubCategory}` records generated from Unicode's official `emoji-test.txt`
  (release 14.0) by `catalog/tools/generate_emoji_catalog.py`.
- Filters, for cross-device rendering safety: fully-qualified emoji only;
  no Flags group, no Component group, no ZWJ sequences, no skin-tone
  modifiers, no regional indicators or tag characters; every emoji fits the
  32-byte SSID budget on its own.
- Updating to a newer Unicode release = run the generator, then
  `python3 -I catalog/tools/sync_catalog.py` (CI fails on `--check` drift).
- Curated combinations live in `catalog/combos.csv` (`Name,Emojis`).
  Windows additionally generates themed combinations from the catalog
  (deterministic seed) — that algorithm is Windows-local for now; curated
  combos are the shared contract.

## SSID and password rules

- SSIDs are limited to 32 octets (802.11). Every catalog emoji is ≤ 32
  UTF-8 bytes, but combinations must be length-checked before use; apps
  warn or reject names exceeding the budget with a clear message.
- Passwords: 8–63 characters (WPA2/WPA3), generated with a cryptographic
  RNG, containing at least one character from every selected class
  (lower / upper / digits / special).
