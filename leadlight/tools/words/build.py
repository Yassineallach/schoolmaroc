"""Turns the lists of this folder into data/words/*.json, after checking them line by line against en.txt.

python3 tools/words/build.py [language ...]
A list has the lines of en.txt in the same order. "#" starts a part, and "|" separates the forms for one and for many.
"""
import json
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).parent
OUT = HERE.parent.parent / "data" / "words"
FORMS = {"ja": 1, "ko": 1, "zh_CN": 1, "zh_TW": 1, "th": 1, "tr": 1, "hu": 1, "fil": 1, "cs": 3, "pl": 3, "ru": 3, "uk": 3}
ORDER = ["de", "es", "fil", "fr", "it", "hu", "nl", "pl", "pt", "tr", "cs", "ru", "uk", "th", "ja", "ko", "zh_CN", "zh_TW"]


def parts(path):
    out = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("#"):
            out.append([line[1:].strip(), []])
        elif line.strip():
            out[-1][1].append(line.strip())
    return out


def slots(text):
    return set(re.findall(r"\{\w+\}", text))


def check(name):
    faults, table = [], {}
    ours, theirs = parts(HERE / "en.txt"), parts(HERE / f"{name}.txt")
    if len(ours) != len(theirs):
        faults.append(f"{len(theirs)} parts, not {len(ours)}")
    for (title, keys), (_, texts) in zip(ours, theirs):
        if len(keys) != len(texts):
            faults.append(f"{title}: {len(texts)} lines, not {len(keys)}")
            continue
        for key, text in zip(keys, texts):
            table[key] = text
            forms = text.split("|")
            most = FORMS.get(name, 2) if "|" in key else 1
            if len(forms) not in (1, most):
                faults.append(f"{len(forms)} forms: {text}")
            for form in forms:
                missing = slots(key) - slots(form)
                if slots(form) - slots(key) or (missing and not (missing == {"{n}"} and len(forms) > 1)):
                    faults.append(f"{sorted(slots(key))} in: {form}")
            if "LEAD1." in key and "LEAD1." not in text:
                faults.append(f"no LEAD1. in: {text}")
    return faults, table


bad = False
OUT.mkdir(exist_ok=True)
for name in sys.argv[1:] or ORDER:
    faults, table = check(name)
    for f in faults:
        print(f"{name}: {f}")
    bad = bad or bool(faults)
    if not faults:
        (OUT / f"{name}.json").write_text(json.dumps(table, ensure_ascii=False, indent=0) + "\n", encoding="utf-8")
        print(f"{name}: {len(table)} texts, {sum(k == t for k, t in table.items())} as in English")
sys.exit(bad)
