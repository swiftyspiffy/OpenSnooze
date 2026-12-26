"""Check the source catalogs and, optionally, an Xcode build. Python 3.9+."""
import argparse
import json
from pathlib import Path
import plistlib
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
CATALOGS = ROOT / "Localization"
LANGUAGES = "en bg de es fi fr it ja ko pt ru uk zh-Hans".split()
TABLES = ("Localizable", "InfoPlist", "AppShortcuts")
# Arguments must retain their type and sequence. A literal percent is valid in UI text.
FORMAT = re.compile(r"%(?:\d+\$)?[-+#0]*(?:\d+|\*)?(?:\.\d+)?(?:hh|h|ll|l|L|z|j|t)?[diuoxXfFeEgGaAcCsSp@]|%%|\$\{applicationName\}")
VERBATIM = ("OpenSnooze", "opensnooze.app", "SLEEP_RECORD.csv", "/api/webhook/", "session_started",
            "session_ended", "night_saved", "event_type", "trigger.json.event_type",
            "msg.payload.event_type", "https://", "mqtts://", "Node-RED", "n8n")


def plural_forms(lang):
    if lang in ("ru", "uk"):
        return {"one", "few", "many", "other"}
    if lang in ("ja", "ko", "zh-Hans"):
        return {"other"}
    return {"one", "other"}


def check_text(source, value):
    if not value.strip() or "\ufffd" in value or "<unk>" in value:
        return "missing or corrupt text"
    if FORMAT.findall(value) != FORMAT.findall(source) or source.count("%") != value.count("%"):
        return "changed format arguments or percent signs"
    for token in VERBATIM:
        if token in source and source.count(token) != value.count(token):
            return f"changed {token}"
    if source.count("**") != value.count("**"):
        return "changed emphasis"


def check_entry(table, key, item):
    locales = item.get("localizations", {})
    if set(locales) != set(LANGUAGES):
        yield f"language mismatch {sorted(set(locales) ^ set(LANGUAGES))}"
    if item.get("extractionState") == "stale":
        yield "stale key"
    source = key
    if table == "InfoPlist":
        source = locales.get("en", {}).get("stringUnit", {}).get("value", "")
    plural = "variations" in locales.get("en", {})
    for lang, entry in locales.items():
        if plural:
            forms = entry.get("variations", {}).get("plural", {})
            if set(forms) != plural_forms(lang):
                yield f"{lang} incorrect plural categories"
            units = [v.get("stringUnit", {}) for v in forms.values()]
        else:
            units = [entry.get("stringSet" if table == "AppShortcuts" else "stringUnit", {})]
        for unit in units:
            if unit.get("state") != "translated":
                yield f"{lang} translation needs review"
            for text in unit.get("values") or [unit.get("value", "")]:
                error = check_text(source, text)
                if error:
                    yield f"{lang} {error}"


def check_compiler(root, catalogs):
    files = list(root.rglob("*.stringsdata"))
    if not files:
        yield f"No Swift string extraction output in {root}"
    missing = set()
    for path in files:
        for table, rows in json.loads(path.read_text()).get("tables", {}).items():
            for row in rows:
                if row["key"] not in catalogs.get(table, {}):
                    missing.add(f"{path.name} missing {table} key {row['key']!r}")
    yield from sorted(missing)


def check_bundle(app, catalogs):
    # Check the app, widget, watch app and its complication.
    watch = app / "Watch/OpenSnoozeWatch.app"
    for bundle in [app, app / "PlugIns/ScoreWidget.appex", watch, watch / "PlugIns/NightComplication.appex"]:
        for lang in LANGUAGES:
            folder = bundle / f"{lang}.lproj"
            if not folder.is_dir():
                yield f"missing {folder}"
                continue
            for table in (TABLES if bundle == app else ("Localizable",)):
                plain = folder / (table + ".strings")
                plural = folder / (table + ".stringsdict")
                values = plistlib.loads(plain.read_bytes()) if plain.exists() else {}
                forms = plistlib.loads(plural.read_bytes()) if plural.exists() else {}
                for key, item in catalogs[table].items():
                    entry = item["localizations"][lang]
                    if "variations" in entry:
                        if key not in forms:
                            yield f"{plural} missing {key!r}"
                    elif "stringSet" in entry:
                        for value in entry["stringSet"]["values"]:
                            if value not in values.values():
                                yield f"{plain} missing phrase for {key!r}"
                    elif values.get(key) != entry["stringUnit"]["value"]:
                        yield f"{plain} missing or outdated {key!r}"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stringsdata-root", type=Path, help="OpenSnooze.build intermediates directory")
    parser.add_argument("--app", type=Path, help="Built OpenSnooze.app")
    args = parser.parse_args()
    errors = []
    catalogs = {}
    for table in TABLES:
        data = json.loads((CATALOGS / (table + ".xcstrings")).read_text())
        if data.get("sourceLanguage") != "en" or not data.get("strings"):
            errors.append(f"{table} missing English source")
        catalogs[table] = data["strings"]
        for key, item in catalogs[table].items():
            errors.extend(f"{table} {key!r} {msg}" for msg in check_entry(table, key, item))
        print(f"{table} — {len(catalogs[table])} keys")
    if args.stringsdata_root:
        errors.extend(check_compiler(args.stringsdata_root, catalogs))
    if args.app and not errors:
        errors.extend(check_bundle(args.app, catalogs))
    if errors:
        for error in errors[:30]:
            print(error, file=sys.stderr)
        sys.exit(f"{len(errors)} localization errors")
    print(f"Passed for {len(LANGUAGES)} languages")


if __name__ == "__main__":
    main()
