#!/usr/bin/env python3
# Copyright (C) 2026 LL200301
# SPDX-License-Identifier: GPL-3.0-only

"""Generate update.json for pixel-ledger-updates release."""

import hashlib
import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUBSPEC = ROOT / "pubspec.yaml"
CHANGELOG = ROOT / "CHANGELOG.md"
APK_PATH = ROOT / "pixel-ledger.apk"
OUT_PATH = ROOT / "update.json"


def main() -> None:
    pub = PUBSPEC.read_text(encoding="utf-8")
    m = re.search(r"^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)", pub, re.M)
    if not m:
        raise RuntimeError("Could not parse version: x.y.z+N from pubspec.yaml")
    version, build = m.group(1), int(m.group(2))

    if not APK_PATH.exists():
        raise FileNotFoundError(f"Missing signed APK at {APK_PATH}")
    apk_bytes = APK_PATH.read_bytes()
    size = len(apk_bytes)
    sha256_hex = hashlib.sha256(apk_bytes).hexdigest()

    notes = []
    if CHANGELOG.exists():
        sections = re.split(r"^##\s+", CHANGELOG.read_text(encoding="utf-8"), flags=re.M)
        if len(sections) > 1:
            for line in sections[1].splitlines():
                s = line.strip()
                if s.startswith("- "):
                    item = s[2:].strip()[:160]
                    if item:
                        notes.append(item)
    if not notes:
        notes = [f"像素账本 v{version} 正式版发布"]

    payload = {
        "package": "com.pixelledger.pixel_ledger",
        "version": version,
        "build": build,
        "size": size,
        "sha256": sha256_hex,
        "notes": notes[:8],
    }
    OUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("Generated update.json:", json.dumps(payload, ensure_ascii=False))


if __name__ == "__main__":
    main()
