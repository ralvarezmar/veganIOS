#!/usr/bin/env python3
"""Fails when a file synced from ralvarezmar/veganlens-config was edited locally.

Synced copies are listed with their SHA-256 in veganlens-config.json at the repository root.
Change them in veganlens-config instead; its sync workflow opens a PR here with the new copies.
"""
import hashlib
import json
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
lock = json.loads((root / "veganlens-config.json").read_text(encoding="utf-8"))
errors = []
for entry in lock["files"]:
    path = root / entry["path"]
    if not path.is_file():
        errors.append(f"missing {entry['path']} (from {entry['source']})")
    elif hashlib.sha256(path.read_bytes()).hexdigest() != entry["sha256"]:
        errors.append(f"{entry['path']} differs from {entry['source']} in veganlens-config v{lock['version']}")
if errors:
    print("Shared VeganLens config copies are out of sync:")
    print("\n".join(f"- {error}" for error in errors))
    print("Edit these files in ralvarezmar/veganlens-config and let its sync PR update this repository.")
    sys.exit(1)
print(f"{len(lock['files'])} shared files match veganlens-config v{lock['version']}.")
