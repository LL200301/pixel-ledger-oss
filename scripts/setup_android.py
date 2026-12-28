#!/usr/bin/env python3
# Copyright (C) 2026 LL200301
# SPDX-License-Identifier: GPL-3.0-only

"""Configure generated Android scaffold for 像素账本 (Pixel Ledger)."""

from pathlib import Path
import re
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / "android"
APP = ANDROID / "app"
MAIN = APP / "src" / "main"
RES = MAIN / "res"
KOTLIN_PKG = MAIN / "kotlin" / "com" / "pixelledger" / "pixel_ledger"

APP_LABEL = "像素账本"
BG_HEX = "#F3EEDB"


def ensure_scaffold() -> None:
    if ANDROID.exists():
        return
    flutter = shutil.which("flutter")
    if not flutter:
        raise SystemExit("请把 Flutter SDK 的 bin 目录加入 PATH。")
    with tempfile.TemporaryDirectory() as tmp:
        project = Path(tmp) / "pixel_ledger"
        subprocess.run([
            flutter, "create", "--no-pub", "--platforms=android",
            "--org", "com.pixelledger", "--project-name", "pixel_ledger",
            str(project),
        ], check=True)
        shutil.copytree(project / "android", ANDROID)


def patch_gradle() -> None:
    for name in ("build.gradle", "build.gradle.kts"):
        path = APP / name
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        text = re.sub(r"minSdk\s*=\s*flutter\.minSdkVersion", "minSdk = 21", text)
        text = re.sub(r"minSdkVersion\s+flutter\.minSdkVersion", "minSdkVersion 21", text)
        # Release builds must use a separately configured signing key.
        text = re.sub(r"\s*signingConfig\s*=\s*signingConfigs\.getByName\(\"debug\"\)\s*", "\n", text)
        text = re.sub(r"(?m)^[ \t]*signingConfig\s+(?:=\s*)?signingConfigs\.debug\s*$", "", text)
        path.write_text(text, encoding="utf-8")
        print(f"Patched {path.relative_to(ROOT)}")


def patch_manifest() -> None:
    manifest_path = MAIN / "AndroidManifest.xml"
    text = manifest_path.read_text(encoding="utf-8")

    # Ensure permissions
    perms = [
        "android.permission.INTERNET",
        "android.permission.ACCESS_NETWORK_STATE",
        "android.permission.REQUEST_INSTALL_PACKAGES",
    ]
    perm_block = "\n".join(f'    <uses-permission android:name="{p}" />' for p in perms)
    for p in perms:
        text = re.sub(rf'\s*<uses-permission\s+android:name="{re.escape(p)}"\s*/>', "", text)
    text = re.sub(r"\s*<application\b", f"\n{perm_block}\n\n    <application", text, count=1)

    # Set display name & security attributes on <application>
    text = re.sub(r'android:label="[^"]*"', f'android:label="{APP_LABEL}"', text, count=1)
    if "android:allowBackup=" not in text:
        text = text.replace("<application", '<application\n        android:allowBackup="false"', 1)
    if "android:usesCleartextTraffic=" not in text:
        text = text.replace("<application", '<application\n        android:usesCleartextTraffic="false"', 1)

    # Add UpdateFileProvider inside <application>
    provider_xml = """
        <provider
            android:name=".UpdateFileProvider"
            android:authorities="${applicationId}.updates"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/update_paths" />
        </provider>
"""
    if "UpdateFileProvider" not in text:
        text = text.replace("</application>", f"{provider_xml}    </application>", 1)

    manifest_path.write_text(text, encoding="utf-8")

    xml_dir = RES / "xml"
    xml_dir.mkdir(parents=True, exist_ok=True)
    (xml_dir / "update_paths.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<paths>\n"
        '    <cache-path name="apk" path="pixel-ledger-update/" />\n'
        "</paths>\n",
        encoding="utf-8",
    )
    print("Patched AndroidManifest.xml and res/xml/update_paths.xml")


def copy_kotlin() -> None:
    KOTLIN_PKG.mkdir(parents=True, exist_ok=True)
    for fname in ("MainActivity.kt", "UpdateInstaller.kt"):
        src = ROOT / "scripts" / fname
        dst = KOTLIN_PKG / fname
        shutil.copy2(src, dst)
        print(f"Copied {fname} -> {dst.relative_to(ROOT)}")


def generate_icons() -> None:
    icon_src = ROOT / "assets" / "app_icon.png"
    if not icon_src.exists():
        print("Using the default Android scaffold icon.")
        return
    from PIL import Image
    base = Image.open(icon_src).convert("RGBA")

    legacy_sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    adaptive_sizes = {
        "mipmap-mdpi": 108,
        "mipmap-hdpi": 162,
        "mipmap-xhdpi": 216,
        "mipmap-xxhdpi": 324,
        "mipmap-xxxhdpi": 432,
    }

    for folder, size in legacy_sizes.items():
        d = RES / folder
        d.mkdir(parents=True, exist_ok=True)
        out = base.resize((size, size), Image.Resampling.NEAREST)
        out.save(d / "ic_launcher.png")

    for folder, size in adaptive_sizes.items():
        d = RES / folder
        d.mkdir(parents=True, exist_ok=True)
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        inner = int(size * 0.64)
        scaled = base.resize((inner, inner), Image.Resampling.NEAREST)
        offset = (size - inner) // 2
        canvas.paste(scaled, (offset, offset), scaled)
        canvas.save(d / "ic_launcher_foreground.png")

    values = RES / "values"
    values.mkdir(parents=True, exist_ok=True)
    (values / "ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{BG_HEX}</color>\n'
        "</resources>\n",
        encoding="utf-8",
    )

    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    adaptive_xml = (
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )
    (anydpi / "ic_launcher.xml").write_text(adaptive_xml, encoding="utf-8")
    (anydpi / "ic_launcher_round.xml").write_text(adaptive_xml, encoding="utf-8")
    print("Generated legacy and adaptive pixel launcher icons")


if __name__ == "__main__":
    ensure_scaffold()
    patch_gradle()
    patch_manifest()
    copy_kotlin()
    generate_icons()
