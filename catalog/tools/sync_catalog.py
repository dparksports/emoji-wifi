#!/usr/bin/env python3
"""Keep every app in the monorepo on the shared emoji catalog.

The canonical sources live in catalog/:
  catalog/EmojiCatalog.json   full 1,364-emoji pool (see generate_emoji_catalog.py)
  catalog/combos.csv          curated emoji combinations shared by all apps

sync_catalog.py (no arguments) copies them to the per-app locations each
build expects, and regenerates ubuntu/single.csv from the catalog so the
CLI's curated-singles menu gets the full pool with descriptions:

  mac/Sources/EmojiWifi/EmojiCatalog.json   (SPM resource, byte copy)
  windows/Services/EmojiCatalog.json        (embedded resource, byte copy)
  android/app/src/main/assets/EmojiCatalog.json  (APK asset, byte copy)
  mac/Sources/EmojiWifi/combos.csv          (byte copy)
  ubuntu/combos.csv                         (byte copy)
  android/app/src/main/assets/combos.csv    (byte copy)
  ubuntu/single.csv                         (generated: "emoji","name" rows)

sync_catalog.py --check makes no changes; it exits non-zero when any copy
has drifted from the canonical files. CI runs this so a catalog change
must land together with its per-app copies.
"""

import json
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
CATALOG = REPO_ROOT / "catalog" / "EmojiCatalog.json"
COMBOS = REPO_ROOT / "catalog" / "combos.csv"

# Byte copies of the canonical files, at the per-app locations each build expects
CATALOG_COPIES = [
    REPO_ROOT / "mac" / "Sources" / "EmojiWifi" / "EmojiCatalog.json",
    REPO_ROOT / "windows" / "Services" / "EmojiCatalog.json",
    REPO_ROOT / "android" / "app" / "src" / "main" / "assets" / "EmojiCatalog.json",
]
COMBOS_COPIES = [
    REPO_ROOT / "mac" / "Sources" / "EmojiWifi" / "combos.csv",
    REPO_ROOT / "ubuntu" / "combos.csv",
    REPO_ROOT / "android" / "app" / "src" / "main" / "assets" / "combos.csv",
]
UBUNTU_SINGLES = REPO_ROOT / "ubuntu" / "single.csv"


def ubuntu_csv(catalog_text: str) -> str:
    """Render the catalog in the dialect ubuntu/emoji_wifi_cli.py parses:
    a header line plus `"emoji","name"` rows. The CLI splits on '","',
    so names must not contain quotes or commas."""
    entries = json.loads(catalog_text)
    seen = set()
    rows = ["Emoji,Description"]
    for entry in entries:
        emoji = entry["Emoji"]
        name = entry["Name"]
        if emoji in seen:
            raise ValueError(f"duplicate emoji in catalog: {emoji}")
        seen.add(emoji)
        if '"' in name or "," in name:
            raise ValueError(
                f"catalog name {name!r} for {emoji} contains a quote or comma; "
                "ubuntu/single.csv would mis-parse it"
            )
        rows.append(f'"{emoji}","{name}"')
    return "\n".join(rows) + "\n"


def main() -> int:
    check_only = "--check" in sys.argv[1:]
    catalog_text = CATALOG.read_text(encoding="utf-8")
    combos_text = COMBOS.read_text(encoding="utf-8")

    # Validate + derive all target contents up front so a malformed catalog
    # aborts before anything is written.
    generated = {path: catalog_text for path in CATALOG_COPIES}
    generated.update({path: combos_text for path in COMBOS_COPIES})
    generated[CATALOG] = catalog_text
    generated[COMBOS] = combos_text
    generated[UBUNTU_SINGLES] = ubuntu_csv(catalog_text)

    def drifted(path: Path, content: str) -> bool:
        # A missing per-app copy is drift too (e.g. first sync of a new app).
        return not path.exists() or path.read_text(encoding="utf-8") != content

    drift = [path for path, content in generated.items() if drifted(path, content)]

    if check_only:
        if drift:
            for path in drift:
                state = "differs from catalog/" if path.exists() else "is missing"
                print(f"DRIFT: {path.relative_to(REPO_ROOT)} {state}")
            print("Run: python3 -I catalog/tools/sync_catalog.py")
            return 1
        print(f"OK: all catalog copies match ({len(json.loads(catalog_text))} emojis, "
              f"{len(combos_text.splitlines()) - 1} combos)")
        return 0

    for path, content in generated.items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
    for path in generated:
        print(f"synced {path.relative_to(REPO_ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
