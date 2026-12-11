#!/usr/bin/env python3
"""Checks the store texts in store/<language>/ against the stores' limits.

Run from the app's folder (make check does): python3 tool/check_store_texts.py

Limits, the strictest of the stores that use each file:
- name.txt: 30 characters (App Store; Google Play allows 30 too).
- subtitle.txt: 30 characters (App Store).
- short_description.txt: 80 characters (Google Play).
- description.txt: 4000 characters (App Store and Google Play).
- keywords.txt: 100 bytes in UTF-8 (App Store counts bytes, so Cyrillic
  and Armenian letters count twice); comma separated, no spaces around the
  commas, each keyword longer than two characters, no repeats, and not the
  app's name, which the App Store matches anyway.
- promotional_text.txt: 170 characters (App Store).
- release_notes.txt: 500 characters (Google Play; the App Store allows 4000).

Every language must have every file, none empty. Exits with 1 on a problem.
"""

from __future__ import annotations

import sys
from pathlib import Path

STORE = Path(__file__).resolve().parent.parent / "store"
APP_NAME = "ZXScanner"

# File: (limit, unit).
LIMITS: dict[str, tuple[int, str]] = {
    "name.txt": (30, "characters"),
    "subtitle.txt": (30, "characters"),
    "short_description.txt": (80, "characters"),
    "description.txt": (4000, "characters"),
    "keywords.txt": (100, "bytes"),
    "promotional_text.txt": (170, "characters"),
    "release_notes.txt": (500, "characters"),
}

SINGLE_LINE = {"name.txt", "subtitle.txt", "short_description.txt", "keywords.txt"}


def size(text: str, unit: str) -> int:
    return len(text.encode("utf-8")) if unit == "bytes" else len(text)


def check_keywords(text: str) -> list[str]:
    problems: list[str] = []
    words = text.split(",")
    seen: set[str] = set()
    for word in words:
        if word != word.strip():
            problems.append(f"space around the keyword {word!r}")
        if len(word.strip()) <= 2:
            problems.append(f"the keyword {word!r} has two characters or fewer")
        key = word.strip().casefold()
        if key in seen:
            problems.append(f"the keyword {word!r} is repeated")
        seen.add(key)
        if key == APP_NAME.casefold():
            problems.append("the app's name is a keyword")
    return problems


def check_language(folder: Path) -> list[str]:
    problems: list[str] = []
    for name, (limit, unit) in LIMITS.items():
        path = folder / name
        where = f"{folder.name}/{name}"
        if not path.is_file():
            problems.append(f"{where}: missing")
            continue
        raw = path.read_text(encoding="utf-8")
        text = raw.rstrip("\n")
        if not text.strip():
            problems.append(f"{where}: empty")
            continue
        if text != text.strip():
            problems.append(f"{where}: starts or ends with spaces")
        if name in SINGLE_LINE and "\n" in text:
            problems.append(f"{where}: must be one line")
        n = size(text, unit)
        if n > limit:
            problems.append(f"{where}: {n} {unit}, the limit is {limit}")
        if name == "name.txt" and text != APP_NAME:
            problems.append(f"{where}: the name is {APP_NAME}")
        if name == "keywords.txt":
            problems.extend(f"{where}: {p}" for p in check_keywords(text))
    for extra in sorted(folder.iterdir()):
        if extra.name not in LIMITS:
            problems.append(f"{folder.name}/{extra.name}: not a store text")
    return problems


def main() -> int:
    languages = sorted(p for p in STORE.iterdir() if p.is_dir())
    if not languages:
        print(f"No languages in {STORE.name}/")
        return 1
    problems: list[str] = []
    for folder in languages:
        problems.extend(check_language(folder))
    if problems:
        print("The store texts break the stores' limits:")
        for p in problems:
            print(f"  {p}")
        return 1
    print(f"The store texts fit ({', '.join(p.name for p in languages)}).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
