#!/usr/bin/env python3
"""Generates the English and German ARB files from the iOS app's string catalog.

The iOS catalog keys are the English texts. Each one gets a stable camelCase id derived from its
words. Strings only the Android app needs live in tool/l10n_android/*.json, one file per feature,
shaped {"id": {"en": "...", "de": "...", "description": "..."}}. Fails when a German translation
is missing.

Usage: tool/xcstrings_to_arb.py [path to the DPSCalc repo]
"""

import json
import os
import re
import sys

repo = sys.argv[1] if len(sys.argv) > 1 else os.environ.get(
    "DPSCALC_REPO", "/Volumes/Workspace/Workspace/DPSCalc")
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
catalog_path = os.path.join(repo, "DPSCalculator/Resources/Localizable.xcstrings")
extra_dir = os.path.join(root, "tool/l10n_android")
out_dir = os.path.join(root, "lib/core/l10n/arb")

FORMAT = re.compile(r"%(?:(\d+)\$)?(lld|ld|d|@|\.\d+f|f)")
MAX_WORDS = 7
RESERVED = {"locale", "localeName", "delegate", "of", "supportedLocales", "localizationsDelegates"}


def make_id(english: str, used: set) -> str:
    text = FORMAT.sub(" value ", english)
    text = text.replace("&", " and ").replace("%", " percent ")
    words = re.findall(r"[A-Za-z0-9]+", text)
    if not words:
        words = ["text"]
    words = words[:MAX_WORDS]
    base = words[0].lower() + "".join(w[:1].upper() + w[1:].lower() for w in words[1:])
    if base[0].isdigit():
        base = "n" + base
    if base in RESERVED:
        base += "Text"
    candidate, n = base, 2
    while candidate in used:
        candidate, n = f"{base}{n}", n + 1
    used.add(candidate)
    return candidate


def placeholders(text: str):
    """Returns the ARB message and the placeholder types, in argument order."""
    kinds = []
    sequential = 0

    def replace(match):
        nonlocal sequential
        position = int(match.group(1)) - 1 if match.group(1) else sequential
        if not match.group(1):
            sequential += 1
        kind = "String" if match.group(2) == "@" else ("double" if "f" in match.group(2) else "int")
        while len(kinds) <= position:
            kinds.append(None)
        kinds[position] = kind
        return "{p%d}" % position

    # iOS writes a literal percent sign as %% in strings that have placeholders.
    message = FORMAT.sub(replace, text).replace("%%", "%")
    return message, kinds


def placeholder_meta(kind: str) -> dict:
    # iOS formats interpolated integers for the locale, with grouping: 20,000 / 20.000.
    return {"type": kind, "format": "decimalPattern"} if kind == "int" else {"type": kind}


def escape_braces(text: str) -> str:
    # ARB messages use ICU syntax: literal braces and apostrophes need quoting.
    return text.replace("'", "''").replace("{", "'{'").replace("}", "'}'")


catalog = json.load(open(catalog_path, encoding="utf-8"))
strings = catalog["strings"]
used, en, de, missing, mapping = set(), {"@@locale": "en"}, {"@@locale": "de"}, [], {}

for english in sorted(strings):
    entry = strings[english]
    german = entry.get("localizations", {}).get("de", {}).get("stringUnit", {}).get("value")
    if german is None:
        missing.append(english)
        continue
    string_id = make_id(english, used)
    mapping[english] = string_id
    en_message, kinds = placeholders(escape_braces(english))
    de_message, de_kinds = placeholders(escape_braces(german))
    if [k for k in kinds] != [k for k in de_kinds]:
        raise SystemExit(f"placeholder mismatch for {english!r}: {kinds} vs {de_kinds}")
    en[string_id] = en_message
    meta = {"description": entry.get("comment", "From the iOS app's string catalog.")}
    if kinds:
        meta["placeholders"] = {f"p{i}": placeholder_meta(kind) for i, kind in enumerate(kinds)}
    en["@" + string_id] = meta
    de[string_id] = de_message

extra_files = sorted(f for f in os.listdir(extra_dir) if f.endswith(".json")) if os.path.isdir(extra_dir) else []
for extra_file in extra_files:
    for string_id, texts in json.load(open(os.path.join(extra_dir, extra_file), encoding="utf-8")).items():
        if string_id in used:
            raise SystemExit(f"{string_id} in l10n_android/{extra_file} collides with another string")
        if "de" not in texts:
            missing.append(string_id)
            continue
        used.add(string_id)
        en_message, kinds = placeholders(escape_braces(texts["en"]))
        de_message, _ = placeholders(escape_braces(texts["de"]))
        en[string_id] = en_message
        meta = {"description": texts.get("description", "Android only.")}
        if kinds:
            meta["placeholders"] = {f"p{i}": placeholder_meta(kind) for i, kind in enumerate(kinds)}
        en["@" + string_id] = meta
        de[string_id] = de_message

if missing:
    raise SystemExit("missing German translations:\n  " + "\n  ".join(missing))

os.makedirs(out_dir, exist_ok=True)
for name, content in (("app_en.arb", en), ("app_de.arb", de)):
    with open(os.path.join(out_dir, name), "w", encoding="utf-8") as f:
        json.dump(content, f, ensure_ascii=False, indent=2)
        f.write("\n")
with open(os.path.join(root, "tool/l10n_ids.json"), "w", encoding="utf-8") as f:
    json.dump(mapping, f, ensure_ascii=False, indent=2, sort_keys=True)
    f.write("\n")

print(f"{len(used)} strings written to {out_dir}; English → id map in tool/l10n_ids.json")
