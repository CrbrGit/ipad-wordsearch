#!/usr/bin/env python3
"""Fails if any text lacks an English or French version, or is missing from the catalog.

Pass the build's intermediates folder to also compare with the strings the compiler found:
  scripts/check_strings.py build/dd/Build/Intermediates.noindex
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
catalog = json.loads((ROOT / "shared" / "Localizable.xcstrings").read_text())["strings"]
errors = []


def values(node):
    if isinstance(node, dict):
        if "stringUnit" in node:
            yield node["stringUnit"]
        for child in node.values():
            yield from values(child)


for key, entry in catalog.items():
    expected = sorted(re.findall(r"%(?:\d+\$)?(@|lld)", key))
    for language in ("en", "fr"):
        units = list(values(entry.get("localizations", {}).get(language, {})))
        if not units:
            errors.append(f"{language}: missing: {key}")
        for unit in units:
            if unit["state"] != "translated" or not unit["value"].strip():
                errors.append(f"{language}: not translated: {key}")
            if sorted(re.findall(r"%(?:\d+\$)?(@|lld)", unit["value"])) != expected:
                errors.append(f"{language}: placeholders differ: {key}")

if len(sys.argv) > 1:
    files = list(pathlib.Path(sys.argv[1]).rglob("*.stringsdata"))
    if not files:
        errors.append("no .stringsdata files found; build the app first")
    used = {}
    for path in files:
        data = json.loads(path.read_text())
        for entries in data.get("tables", {}).values():
            for item in entries:
                used.setdefault(item["key"], pathlib.Path(data.get("source", path.name)).name)
    errors += [f"not in the catalog: {key!r} ({where})" for key, where in sorted(used.items()) if key and key not in catalog]
    errors += [f"no longer used: {key!r}" for key in sorted(set(catalog) - set(used))]

print("\n".join(errors) or f"{len(catalog)} texts complete in English and French")
sys.exit(bool(errors))
