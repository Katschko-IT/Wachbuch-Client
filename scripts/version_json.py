#!/usr/bin/env python3
"""Erzeugt version.json für das Selbst-Update der Variante „direct“ (docs/UPDATES.md).

Version und Buildnummer kommen aus pubspec.yaml, die Update-Notiz aus dem
ersten Absatz der Version in CHANGELOG.md, die Prüfsumme aus der fertigen APK.

Aufruf: python3 -I scripts/version_json.py --apk <apk> --cert <64 hex> --out <version.json>
"""

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

APK_BASE = "https://app.katschko.de/download/staffeta/"
PAGE = "https://app.katschko.de/staffeta/#download"
MAX_NOTES = 1000


def read_version(pubspec: str) -> tuple[str, int]:
    match = re.search(r"^version:\s*(\d+\.\d+\.\d+)\+([1-9]\d*)\s*$", pubspec, re.M)
    if not match:
        raise ValueError("version in pubspec.yaml hat nicht die Form X.Y.Z+N.")
    return match.group(1), int(match.group(2))


def read_notes(changelog: str, version: str) -> str:
    """Erster Absatz der Version als Klartext; leer, wenn gleich eine Liste folgt."""
    match = re.search(rf"^## {re.escape(version)}(?=\s|$).*?\n(.*?)(?=^## |\Z)", changelog, re.M | re.S)
    if not match:
        raise ValueError(f"CHANGELOG.md hat keinen Abschnitt „## {version}“.")
    paragraph = match.group(1).strip().split("\n\n", 1)[0]
    if paragraph.startswith(("#", "- ", "* ")):
        return ""
    plain = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", paragraph)
    return " ".join(re.sub(r"[*`]", "", plain).split())[:MAX_NOTES]


def build(apk: Path, cert: str, pubspec: str, changelog: str) -> dict:
    name, code = read_version(pubspec)
    expected = f"Staffeta_{name}-release.apk"
    if apk.name != expected:
        raise ValueError(f"APK heißt {apk.name}, erwartet {expected}.")
    cert = cert.strip().lower().replace(":", "")
    if not re.fullmatch(r"[0-9a-f]{64}", cert):
        raise ValueError("Zertifikats-Fingerabdruck ist kein SHA-256 (64 Hex-Zeichen).")
    info = {
        "versionCode": code,
        "versionName": name,
        "url": PAGE,
        "apk": APK_BASE + expected,
        "sha256": hashlib.sha256(apk.read_bytes()).hexdigest(),
        "cert_sha256": cert,
    }
    notes = read_notes(changelog, name)
    if notes:
        info["notes"] = notes
    return info


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--apk", required=True, type=Path)
    parser.add_argument("--cert", required=True)
    parser.add_argument("--out", required=True, type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parent.parent
    try:
        info = build(
            args.apk,
            args.cert,
            (root / "pubspec.yaml").read_text(encoding="utf-8"),
            (root / "CHANGELOG.md").read_text(encoding="utf-8"),
        )
    except (OSError, ValueError) as error:
        print(f"::error::version.json: {error}", file=sys.stderr)
        return 1
    text = json.dumps(info, ensure_ascii=False, indent=2) + "\n"
    args.out.write_text(text, encoding="utf-8")
    print(text, end="")
    return 0


if __name__ == "__main__":
    sys.exit(main())
