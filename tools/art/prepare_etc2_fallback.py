#!/usr/bin/env python3
"""Build an isolated Android ETC2-source project copy (never edits checkout).

Godot chooses ASTC for high-quality mobile imports, ETC2 for other VRAM
imports. A device without reliably supported ASTC should be tested against
an explicit ETC2 export, not a false claim of per-texture automatic fallback.
"""
from __future__ import annotations
import argparse
from pathlib import Path
import shutil
import re


def stage(source: Path, target: Path) -> int:
    source = source.resolve(strict=True)
    target = target.resolve()
    if not (source / "project.godot").is_file():
        raise ValueError(f"Not a Godot project: {source}")
    if source == target or source in target.parents or target.exists():
        raise ValueError("Destination must be new and outside source project")
    shutil.copytree(source, target, ignore=shutil.ignore_patterns(".godot", ".git", "builds"))
    changed = 0
    for imp in (target / "assets").rglob("*.import"):
        text = imp.read_text(encoding="utf-8")
        if re.search(r"(?m)^importer=\"texture\"$", text) and re.search(r"(?m)^compress/mode=2$", text):
            updated = re.sub(r"(?m)^compress/high_quality=true$", "compress/high_quality=false", text)
            if updated != text:
                imp.write_text(updated, encoding="utf-8")
                changed += 1
    return changed


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    count = stage(args.source, args.destination)
    print(f"Staged {count} ETC2 overrides at {args.destination}. Reimport this copy before export.")


if __name__ == "__main__":
    main()
