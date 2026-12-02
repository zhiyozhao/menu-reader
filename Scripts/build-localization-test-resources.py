#!/usr/bin/env python3
"""Build deterministic .strings test fixtures from the String Catalog."""

import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "Sources/MenuReader/Resources/Localizable.xcstrings"
RESOURCES = ROOT / "Tests/MenuReaderTests/Resources"


def expected_files():
    catalog = json.loads(CATALOG.read_text())
    for language in ("en", "zh-Hans"):
        lines = []
        for key in sorted(catalog["strings"]):
            localization = catalog["strings"][key]["localizations"][language]
            value = localization["stringUnit"]["value"]
            escaped_key = key.replace("\\", "\\\\").replace('"', '\\"')
            escaped_value = value.replace("\\", "\\\\").replace('"', '\\"')
            escaped_value = escaped_value.replace("\n", "\\n")
            lines.append(f'"{escaped_key}" = "{escaped_value}";')
        yield RESOURCES / f"{language}.lproj/Localizable.strings", "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    stale = []
    for path, content in expected_files():
        if not path.exists() or path.read_text() != content:
            stale.append(str(path.relative_to(ROOT)))
        if not args.check:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content)
    if stale:
        message = "Outdated localization fixtures: " + ", ".join(stale)
        if args.check:
            raise SystemExit(message)
        print("Regenerated " + message)


if __name__ == "__main__":
    main()
