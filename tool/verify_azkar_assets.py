"""Prove assets/files/azkar/{morning,evening}.json against their sources.

* tool/azkar_source/ holds the files SOURCE.md names, with those sha256s.
* Rebuilding from the source gives the assets byte for byte.
* Every word of the book in the assets (each dhikr's text outside its Quran
  passages, its instruction, virtue, references, evening wording and glosses,
  and the preface) is in the source chapter. This check reads the source on
  its own, more simply than the build does: the page bodies and the
  footnotes as plain text, compared after the same whitespace rule.
* Every Quran passage is the KFGQPC text of its ayat, exactly
  (tool/quran_source/kfgqpc), and the app's own Mushaf text (assets/quran);
  and its letters are the letters of the passage the book prints there, so
  the ayat are the right ones.
* The counts: 24 azkar in the chapter (75-98), 23 in the morning (not 97,
  "إذا أمسى"), 21 in the evening (not 93-95, "إذا أصبح"), in the book's order;
  the repeat counts and which azkar have a virtue.

Exit status 0 when everything holds.

    python tool/verify_azkar_assets.py
"""

from __future__ import annotations

import difflib
import hashlib
import html
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tool"))
import build_azkar_assets as build  # noqa: E402

SOURCE_DIR = ROOT / "tool" / "azkar_source"
KFGQPC = ROOT / "tool" / "quran_source" / "kfgqpc" / "hafsData_v2-0.json"

EXPECTED_COUNTS = {
    76: 3, 80: 4, 82: 3, 83: 7, 86: 3, 87: 3, 91: 100, 92: 10,
    93: 100, 94: 3, 96: 100, 97: 3, 98: 10,
}  # every other dhikr: once
WITH_VIRTUE = {75, 76, 79, 80, 81, 83, 86, 87, 91, 93, 97, 98}
MORNING_ONLY = {93, 94, 95}
EVENING_ONLY = {97}

failures: list[str] = []


def check(ok: bool, what: str) -> None:
    if not ok:
        failures.append(what)


def norm(text: str) -> str:
    return build.norm(text)


def source_text() -> tuple[str, list[str]]:
    """The chapter's page bodies as one plain text, and its footnotes."""
    with zipfile.ZipFile(SOURCE_DIR / "3969.data.zip") as z:
        data = json.loads(z.read("3969.data.json").decode("utf-8"))
    pages = {p["id"]: p["content"] for p in data["pages"]}
    bodies, notes = [], []
    for page_id in range(build.FIRST_PAGE_ID, build.LAST_PAGE_ID + 1):
        body, footer = re.split(r'<p[^>]*>\s*<div class="g-page-separator"', pages[page_id], maxsplit=1)
        body = re.sub(r'<a [^>]*class="g-footnote-link"[^>]*>.*?</a>', " ", body)
        bodies.append(html.unescape(re.sub(r"<[^>]+>", " ", body)))
        footer = re.sub(r'<span id="foot-\d+" class="g-footnote-target">.*?</span>', "\n@@", footer)
        footer = html.unescape(re.sub(r"<[^>]+>", " ", footer))
        notes += [norm(n) for n in footer.split("\n@@")[1:]]
    # A footnote can run on to the next paragraph; that is still one footnote.
    return norm(" ".join(bodies)), notes


def without(note: str, virtue: str) -> str:
    """A footnote with its virtue sentence (and the quotes or the comma the
    build trims from it) taken out."""
    rest = norm(norm(note.replace(virtue, " ")).replace("(( ))", " "))
    return norm(re.sub(r"(^|\. )، ?", r"\1", rest))


def skeleton(text: str) -> str:
    text = re.sub(r"[ً-ٰٟۖ-ۭـ]", "", text)
    for a, b in (("[إأآٱ]", "ا"), ("ى", "ي"), ("ة", "ه"), ("[ؤئء]", "")):
        text = re.sub(a, b, text)
    return re.sub(r"[^ء-ي]", "", text)


def main() -> int:
    # 1. The stored source is the one SOURCE.md names.
    source_md = (SOURCE_DIR / "SOURCE.md").read_text(encoding="utf-8")
    for name in ("3969.data.zip", "3969.ris"):
        digest = hashlib.sha256((SOURCE_DIR / name).read_bytes()).hexdigest()
        check(f"`{digest}`" in source_md, f"{name}: sha256 {digest} is not the one in SOURCE.md")

    # 2. The assets are what the build makes of it.
    built = build.build()
    for kind, collection in built.items():
        path = build.OUT_DIR / f"{kind}.json"
        check(path.read_bytes() == build.render(collection).encode("utf-8"),
              f"{path.name} is not what tool/build_azkar_assets.py builds")

    body, notes = source_text()
    notes_text = " | ".join(notes)
    kfgqpc = {
        (r["sura_no"], r["aya_no"]): r
        for r in json.loads(KFGQPC.read_text(encoding="utf-8-sig"))
    }
    app_ayat = build.ayah_texts()
    book_passages = build.book_passages()

    in_body = lambda s: norm(s) in body  # noqa: E731
    in_notes = lambda s: norm(s) in notes_text  # noqa: E731

    collections = {
        kind: json.loads((build.OUT_DIR / f"{kind}.json").read_text(encoding="utf-8"))
        for kind in ("morning", "evening")
    }
    stats = {"book parts": 0, "quran passages": 0, "virtues": 0, "references": 0,
             "evening notes": 0, "glosses": 0}
    for kind, collection in collections.items():
        pre = collection["preface"]
        check(in_body(pre["text"]), f"{kind}: preface text not in the source")
        check(pre["note"] in notes, f"{kind}: preface note is not a footnote of the source")
        for item in collection["azkar"]:
            n = item["number"]
            where = f"{kind} {n}"
            quran = [p for p in item["parts"] if "quran" in p]
            for part in item["parts"]:
                if "quran" not in part:
                    check(in_body(part["text"]), f"{where}: text not in the source: {part['text'][:40]}")
                    stats["book parts"] += 1
            for k, part in enumerate(quran):
                sura, span = part["quran"].split(":")
                first, last = map(int, span.split("-"))
                sura = int(sura)
                want = " ".join(kfgqpc[(sura, a)]["aya_text"] for a in range(first, last + 1))
                check(part["text"] == want, f"{where}: {part['quran']} is not KFGQPC's text")
                app = " ".join(app_ayat[(sura, a)] for a in range(first, last + 1))
                check(part["text"] == app, f"{where}: {part['quran']} is not the app's Mushaf text")
                emlaey = " ".join(kfgqpc[(sura, a)]["aya_text_emlaey"] for a in range(first, last + 1))
                ratio = difflib.SequenceMatcher(None, skeleton(book_passages[n][k]), skeleton(emlaey)).ratio()
                check(ratio >= 0.95, f"{where}: {part['quran']} is not the passage the book prints ({ratio:.2f})")
                stats["quran passages"] += 1
            if item["instruction"]:
                check(in_body(item["instruction"]), f"{where}: instruction not in the source")
            check(item["count"] == EXPECTED_COUNTS.get(n, 1), f"{where}: count {item['count']}")
            check(bool(item["virtue"]) == (n in WITH_VIRTUE), f"{where}: virtue present: {bool(item['virtue'])}")
            if item["virtue"]:
                check(in_notes(item["virtue"]), f"{where}: virtue not in the source's footnotes")
                stats["virtues"] += 1
            check(bool(item["references"]), f"{where}: no reference")
            for ref in item["references"]:
                # A reference is a footnote, or a footnote with its virtue taken out.
                whole = ref in notes or any(
                    norm(ref) == without(note, item["virtue"])
                    for note in notes if item["virtue"] and item["virtue"] in note
                )
                check(whole, f"{where}: reference is not a footnote of the source: {ref[:50]}")
                stats["references"] += 1
            for note in item["eveningNotes"]:
                check(note in notes and note.startswith("وإذا أمسى"), f"{where}: evening note not a footnote")
                stats["evening notes"] += 1
            check(kind == "evening" or not item["eveningNotes"], f"{where}: evening note in the morning")
            for gloss in item["glosses"]:
                check(in_body(gloss["word"]) and in_notes(gloss["meaning"]), f"{where}: gloss not in the source")
                stats["glosses"] += 1

    # 3. The counts and the book's order.
    numbers = {k: [i["number"] for i in c["azkar"]] for k, c in collections.items()}
    chapter = list(range(build.FIRST_ITEM, build.LAST_ITEM + 1))
    check(len(chapter) == 24, "the chapter has 24 azkar")
    check(numbers["morning"] == [n for n in chapter if n not in EVENING_ONLY], f"morning: {numbers['morning']}")
    check(numbers["evening"] == [n for n in chapter if n not in MORNING_ONLY], f"evening: {numbers['evening']}")
    check(len(numbers["morning"]) == 23 and len(numbers["evening"]) == 21, "23 morning and 21 evening azkar")

    print(f"chapter: {len(chapter)} azkar (75-98); morning {len(numbers['morning'])}, "
          f"evening {len(numbers['evening'])}")
    print("checked (both files): " + ", ".join(f"{v} {k}" for k, v in stats.items()))
    if failures:
        print(f"\nFAILED ({len(failures)}):")
        for f in failures:
            print(" -", f)
        return 1
    print("OK: the azkar assets match their sources.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
