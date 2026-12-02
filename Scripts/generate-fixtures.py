#!/usr/bin/env python3
"""Generate small deterministic synthetic book fixtures; never reads user books."""

import argparse
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOOKS = ROOT / "Fixtures/Books"
FILES = {
    "sample.txt": "Synthetic fixture only.\n雨还在下，陈守一站在旧站台的雨棚下。\n",
    "en-basic.txt": "Synthetic English fixture. The rain falls on the platform.\n",
    "zh-basic.txt": "合成中文样例。雨还在下，陈守一站在旧站台的雨棚下。\n",
    "crlf.txt": "Synthetic first line.\r\nSynthetic second line.\r\n",
    "empty.txt": "",
}
ENCODED = {
    "gb18030.txt": ("合成编码样例：雨还在下。\n", "gb18030"),
}


def expected(path):
    if path.name in FILES:
        return FILES[path.name].encode("utf-8")
    text, encoding = ENCODED[path.name]
    return text.encode(encoding)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    stale = []
    for path in sorted(BOOKS.glob("*.txt")):
        if path.read_bytes() != expected(path):
            stale.append(path.name)
        if not args.check:
            path.write_bytes(expected(path))
    for name in set(FILES) | set(ENCODED):
        path = BOOKS / name
        if not path.exists():
            stale.append(name)
        if not args.check:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(expected(path))
    if stale and args.check:
        raise SystemExit("Outdated fixtures: " + ", ".join(stale))
    if stale:
        print("Regenerated fixtures: " + ", ".join(stale))


if __name__ == "__main__":
    main()
