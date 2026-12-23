"""Draft missing UI translations locally. Never overwrite an existing translation."""
import argparse
import json
import urllib.request

from validate_catalog import CATALOGS, LANGUAGES, check_text


NAMES = {
    "bg": "Bulgarian", "de": "German", "es": "Spanish", "fi": "Finnish",
    "fr": "French", "it": "Italian", "ja": "Japanese", "ko": "Korean",
    "pt": "Brazilian Portuguese", "ru": "Russian", "uk": "Ukrainian",
    "zh-Hans": "Simplified Chinese",
}


def draft(source, lang):
    prompt = (
        f"Translate this iOS interface string to {NAMES[lang]} for a CPAP app. "
        "Use concise, natural language for an older adult. A machine is a CPAP device. "
        "A session is a period of therapy. Preserve names, units, numbers, technical tokens, "
        "all printf placeholders in order, and formatting. Return only the translation.\n\n"
        + source.strip()
    )
    data = json.dumps({"model": "translategemma:12b", "prompt": prompt, "stream": False,
                       "options": {"temperature": 0}}).encode()
    request = urllib.request.Request("http://127.0.0.1:11434/api/generate", data=data,
                                     headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=120) as response:
        value = json.load(response)["response"].strip()
    return source[:len(source) - len(source.lstrip())] + value + source[len(source.rstrip()):]


def missing(strings, languages):
    for key, item in strings.items():
        locales = item.get("localizations", {})
        if item.get("extractionState") == "stale" or not item.get("shouldTranslate", True):
            continue
        if any("variations" in entry or "substitutions" in entry for entry in locales.values()):
            continue  # Each plural form needs separate translation in Xcode.
        source = locales.get("en", {}).get("stringUnit", {}).get("value", key)
        for lang in languages:
            if lang not in locales:
                yield key, lang, source


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--language", choices=sorted(NAMES))
    parser.add_argument("--write", action="store_true", help="Run local Ollama and save drafts for review")
    args = parser.parse_args()
    file = CATALOGS / "Localizable.xcstrings"
    data = json.loads(file.read_text())
    languages = [args.language] if args.language else [lang for lang in LANGUAGES if lang != "en"]
    items = list(missing(data["strings"], languages))
    print(f"{len(items)} missing UI translations")
    changed = False
    for key, lang, source in items:
        print(lang, key)
        if not args.write:
            continue
        text = draft(source, lang)
        error = check_text(source, text)
        if error:
            print(f"  Skipped — {error}")
            continue
        locales = data["strings"][key].setdefault("localizations", {})
        locales.setdefault("en", {"stringUnit": {"state": "translated", "value": source}})
        locales[lang] = {"stringUnit": {"state": "needs_review", "value": text}}
        changed = True
    if changed:
        temp = file.with_suffix(".tmp")
        temp.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
        temp.replace(file)


if __name__ == "__main__":
    main()
