"""Build assets/files/azkar/{morning,evening}.json from Hisn al-Muslim.

Source: tool/azkar_source/3969.data.zip, the book as al-Maktaba al-Shamela
publishes it through ketabonline.com (see tool/azkar_source/SOURCE.md). The
chapter is 27, "أذكار الصباح والمساء", items 75-98, printed pages 54-68.

Nobody types azkar or Quran text here. Every string written is cut, verbatim,
out of the source, except that whitespace is normalised (``norm``). The Quran
passages are not taken from the book at all: they come from the app's own
KFGQPC text (assets/quran), by ayah reference.

What is decided by hand is listed in this file and nowhere else:

* ``QURAN``: which ayat each Quran passage in the chapter is. The source marks
  al-Ikhlas, al-Falaq and an-Nas as ayat; it does not mark Ayat al-Kursi, so
  that passage is found by the word it starts at.
* how a footnote is read: one starting "وإذا أمسى" gives the evening wording;
  one inside the dhikr that is not that glosses the word before it; one at
  the end gives the references, and its "من قالها ..." (or "(( من صلّى ...
  ))") sentence, when it has one, is the virtue.
* morning-only and evening-only: the book's own instruction, "إذا أصبح" or
  "إذا أمسى".

Deterministic: the same source gives the same bytes.
tool/verify_azkar_assets.py proves the result against the source.

    python tool/build_azkar_assets.py
"""

from __future__ import annotations

import html
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE_ZIP = ROOT / "tool" / "azkar_source" / "3969.data.zip"
QURAN_PAGES = ROOT / "assets" / "quran" / "pages"
OUT_DIR = ROOT / "assets" / "files" / "azkar"

# The chapter, as the source numbers its pages (page id, not printed page).
FIRST_PAGE_ID = 53
LAST_PAGE_ID = 67
CHAPTER = 27
FIRST_ITEM = 75
LAST_ITEM = 98

# Quran passages in the chapter: item -> one (sura, first ayah, last ayah) per
# passage, in order. The source marks 76's three suras with g-aya; 75's Ayat
# al-Kursi is unmarked: it starts at word QURAN_START_WORD[75] (counting from
# 0) of the item, after the five words of the isti'adha.
QURAN = {
    75: [(2, 255, 255)],
    76: [(112, 1, 4), (113, 1, 5), (114, 1, 6)],
}
QURAN_START_WORD = {75: 5}

SOURCE_INFO = {
    "book": "حِصن المسلمِ مِن أذكار الكتاب والسُّنة",
    "author": "د. سعيد بن علي بن وهف القحطاني",
    "chapter": "٢٧ - أَذْكَارُ الصَّبَاحِ وَالْمَسَاءِ",
    "edition": "مطبعة سفير، الرياض، توزيع مؤسسة الجريسي (ترقيم الكتاب موافق للمطبوع)",
    "pages": "٥٤-٦٨",
    "via": "المكتبة الشاملة، عبر جامع الكتب الإسلامية: https://ketabonline.com/ar/books/3969",
}

TITLES = {"morning": "أذكار الصباح", "evening": "أذكار المساء"}

# Markers the HTML is reduced to before it is cut up.
FOOT_OPEN, FOOT_CLOSE = "", ""
AYA_OPEN, AYA_CLOSE = "", ""
LIST_OPEN, LIST_CLOSE = "", ""

HARAKAT = re.compile("[ً-ْٰـ]")
ARABIC_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")


def norm(text: str) -> str:
    """Whitespace only: runs become one space, none before , . : or ؛, and
    none at either end. Applied the same way by the verifier."""
    text = re.sub(r"\s+", " ", text)
    text = re.sub(r" (?=[،.:؛])", "", text)
    return text.strip()


def bare(text: str) -> str:
    """Letters only, for matching instructions such as "ثلاثَ مرَّاتٍ"."""
    return HARAKAT.sub("", text)


def load_pages() -> dict[int, str]:
    with zipfile.ZipFile(SOURCE_ZIP) as z:
        data = json.loads(z.read("3969.data.json").decode("utf-8"))
    return {p["id"]: p["content"] for p in data["pages"]}


def to_markers(fragment: str, page_id: int) -> str:
    """One paragraph of source HTML as text with markers for footnote links,
    ayat and list numbers."""
    s = re.sub(
        r'<a href="#foot-(\d+)" class="g-footnote-link">\([^)]*\)</a>',
        lambda m: f"{FOOT_OPEN}{page_id}:{m.group(1)}{FOOT_CLOSE}",
        fragment,
    )
    s = re.sub(r'<span class="g-aya">(.*?)</span>', AYA_OPEN + r"\1" + AYA_CLOSE, s)
    s = re.sub(r'<span class="g-list">([^<]*)</span>', LIST_OPEN + r"\1" + LIST_CLOSE, s)
    s = re.sub(r"<[^>]+>", "", s)
    return html.unescape(s)


def read_chapter(pages: dict[int, str]) -> tuple[str, dict[str, str]]:
    """The chapter's running text (pages joined, footers out) and its
    footnotes by "page:number"."""
    body: list[str] = []
    notes: dict[str, str] = {}
    for page_id in range(FIRST_PAGE_ID, LAST_PAGE_ID + 1):
        content = pages[page_id]
        paras = re.findall(r'<p class="g-paragraph[^"]*" id="p-\d+">(.*?)</p>', content, flags=re.S)
        in_footer = False
        last_note = None
        for para in paras:
            if "g-page-separator" in para:
                in_footer = True
                continue
            if not in_footer:
                body.append(to_markers(para, page_id))
                continue
            target = re.search(r'<span id="foot-(\d+)" class="g-footnote-target">', para)
            text = re.sub(r"<[^>]+>", "", re.sub(r'<span class="g-list">.*?</span>\s*</span>', "", para, count=1, flags=re.S) if target else para)
            text = html.unescape(text)
            if target:
                last_note = f"{page_id}:{target.group(1)}"
                notes[last_note] = norm(text)
            elif last_note and norm(text):
                # A footnote running on into the next paragraph.
                notes[last_note] = norm(notes[last_note] + " " + text)
    return " ".join(body), notes


def ayah_texts() -> dict[tuple[int, int], str]:
    """Every ayah as the app has it: rebuilt from the Mushaf page assets the
    way GetAyahText rebuilds it."""
    text: dict[tuple[int, int], str] = {}
    for path in sorted(QURAN_PAGES.glob("*.json")):
        page = json.loads(path.read_text(encoding="utf-8"))
        for line in page["lines"]:
            if line["t"] != "a":
                continue
            for sura, ayah, _index, toks, seps in line["segs"]:
                out = [text.get((sura, ayah), "")]
                for i, tok in enumerate(toks):
                    out.append(tok)
                    if i < len(seps):
                        out.append(seps[i])
                text[(sura, ayah)] = "".join(out)
    return text


def quran_passage(ayat: dict[tuple[int, int], str], sura: int, first: int, last: int) -> str:
    return " ".join(ayat[(sura, a)] for a in range(first, last + 1))


def split_items(chapter: str) -> tuple[str, dict[int, str]]:
    """The preface and each numbered item's raw text, by the book's number."""
    starts = [(m.start(), m.end(), m.group(1)) for m in re.finditer(LIST_OPEN + r"([^" + LIST_CLOSE + r"]*)" + LIST_CLOSE, chapter)]
    numbers = []
    for start, end, label in starts:
        n = int(label.translate(ARABIC_DIGITS).replace("-", "").strip())
        numbers.append((start, end, n))
    head = next(i for i, (_, _, n) in enumerate(numbers) if n == CHAPTER)
    stop = next(i for i, (_, _, n) in enumerate(numbers) if i > head and n == CHAPTER + 1)
    chunks = numbers[head:stop + 1]
    # Text after the chapter heading up to item 75 is the heading then the preface.
    preface_raw = chapter[chunks[0][1]:chunks[1][0]]
    items: dict[int, str] = {}
    for (_, end, n), (next_start, _, _) in zip(chunks[1:-1], chunks[2:]):
        items[n] = chapter[end:next_start]
    expected = list(range(FIRST_ITEM, LAST_ITEM + 1))
    if list(items) != expected:
        sys.exit(f"items are {list(items)}, expected {expected}")
    return preface_raw, items


FOOT_RE = re.compile(FOOT_OPEN + r"([^" + FOOT_CLOSE + r"]*)" + FOOT_CLOSE)


def strip_markers(text: str) -> str:
    return norm(FOOT_RE.sub(" ", text).replace(AYA_OPEN, " ").replace(AYA_CLOSE, " "))


# Where the references start once a virtue sentence has been read.
REFERENCE_STARTS = (" أخرجه", " أحمد،", " مسلم،", " البخاري،")
VIRTUE_START = re.compile(r"(?:\(\( )?من (?:قالها|صلّى)")


def read_note(note: str) -> tuple[str, str]:
    """A reference footnote as (virtue, references)."""
    m = VIRTUE_START.search(note)
    if not m:
        return "", note
    rest = note[m.start():]
    cut = min((i for i in (rest.find(s) for s in REFERENCE_STARTS) if i > 0), default=-1)
    if cut < 0:
        sys.exit(f"no reference after the virtue in: {note}")
    virtue = rest[:cut].strip().rstrip("،").strip()
    # A virtue quoted as the hadith's words keeps the words, not the quotes.
    if virtue.startswith("((") and virtue.endswith("))"):
        virtue = virtue[2:-2].strip()
    reference = norm(note[:m.start()] + " " + rest[cut:])
    return virtue, reference


COUNT_WORDS = (("مائة", 100), ("مائه", 100), ("عشر", 10), ("سبع", 7), ("أربع", 4), ("ثلاث", 3))


def count_of(instruction: str) -> int:
    letters = bare(instruction)
    for word, n in COUNT_WORDS:
        if word in letters:
            return n
    return 1


def build_item(number: int, raw: str, notes: dict[str, str], ayat) -> dict:
    ordinal = number - FIRST_ITEM + 1
    m = re.match(r"\s*\(([٠-٩]+)\)", raw)
    if not m or int(m.group(1).translate(ARABIC_DIGITS)) != ordinal:
        sys.exit(f"item {number}: no ordinal ({ordinal}) at its start")
    raw = raw[m.end():]

    # The dhikr, and what the book says after it.
    if "((" in raw:
        text_raw = raw[raw.index("((") + 2:raw.rindex("))")]
        tail_raw = raw[raw.rindex("))") + 2:]
    else:
        tail = re.search(r"(\([^()]*\))\s*((?:" + FOOT_OPEN + r"[^" + FOOT_CLOSE + r"]*" + FOOT_CLOSE + r"\s*)*)\.?\s*$", raw)
        if tail and "مر" in bare(tail.group(1)):
            text_raw, tail_raw = raw[:tail.start()], raw[tail.start():]
        else:
            # Only footnotes and the full stop follow the text.
            end = re.search(r"((?:\s*" + FOOT_OPEN + r"[^" + FOOT_CLOSE + r"]*" + FOOT_CLOSE + r")*)\s*\.?\s*$", raw)
            text_raw, tail_raw = raw[:end.start()], raw[end.start():]
    instruction = norm(FOOT_RE.sub(" ", tail_raw)).rstrip(".").strip()

    # Footnotes inside the dhikr: evening wording, or a word's gloss.
    evening, glosses = [], []
    for fm in FOOT_RE.finditer(text_raw):
        note = notes[fm.group(1)]
        if note.startswith("وإذا أمسى"):
            evening.append(note)
        else:
            before = strip_markers(text_raw[:fm.start()]).split(" ")[-1]
            glosses.append({"word": before, "meaning": note.rstrip(".")})
    # Footnotes after it: virtue and references.
    virtue, references = "", []
    for fm in FOOT_RE.finditer(tail_raw):
        v, ref = read_note(notes[fm.group(1)])
        if v:
            virtue = v
        references.append(ref)

    # The dhikr's parts: the book's words, and Quran passages from KFGQPC.
    parts = []
    passages = list(QURAN.get(number, []))
    book_text = text_raw
    if number in QURAN_START_WORD:
        i = [m.start() for m in re.finditer(r"\S+", book_text)][QURAN_START_WORD[number]]
        pieces = [(False, book_text[:i]), (True, book_text[i:])]
    else:
        pieces = []
        for k, piece in enumerate(re.split("[" + AYA_OPEN + AYA_CLOSE + "]", book_text)):
            pieces.append((k % 2 == 1, piece))
    for is_quran, piece in pieces:
        if is_quran:
            if not passages:
                sys.exit(f"item {number}: a Quran passage with no reference in QURAN")
            sura, first, last = passages.pop(0)
            parts.append({
                "quran": f"{sura}:{first}-{last}",
                "text": quran_passage(ayat, sura, first, last),
                "book": strip_markers(piece),
            })
        else:
            # A piece after a passage opens with the stop that ended it.
            text = strip_markers(piece).lstrip(".، ")
            if re.search(r"[ء-ي]", text):
                parts.append({"text": text})
    if passages:
        sys.exit(f"item {number}: QURAN lists more passages than the source has")

    return {
        "number": number,
        "parts": parts,
        "count": count_of(instruction),
        "instruction": instruction,
        "virtue": virtue,
        "references": references,
        "eveningNotes": evening,
        "glosses": glosses,
    }


def build() -> dict[str, dict]:
    pages = load_pages()
    chapter, notes = read_chapter(pages)
    preface_raw, raw_items = split_items(chapter)
    ayat = ayah_texts()

    # The heading's words, then the preface and its footnote.
    pm = FOOT_RE.search(preface_raw)
    preface_text = strip_markers(preface_raw[:pm.start()])
    preface_text = preface_text[preface_text.index("الْحَمْدُ"):]
    preface = {"text": preface_text, "note": notes[pm.group(1)]}

    items = [build_item(n, raw, notes, ayat) for n, raw in raw_items.items()]

    out = {}
    for kind in ("morning", "evening"):
        chosen = []
        for item in items:
            when = bare(item["instruction"])
            if kind == "morning" and "إذا أمسى" in when:
                continue
            if kind == "evening" and "إذا أصبح" in when:
                continue
            entry = dict(item)
            # The book gives the morning wording; the evening one is its note.
            if kind == "morning":
                entry["eveningNotes"] = []
            chosen.append(entry)
        out[kind] = {
            "title": TITLES[kind],
            "source": SOURCE_INFO,
            "preface": preface,
            "azkar": chosen,
        }
    return out


def book_passages() -> dict[int, list[str]]:
    """The book's own wording of each Quran passage (for the verifier)."""
    pages = load_pages()
    chapter, notes = read_chapter(pages)
    _, raw_items = split_items(chapter)
    ayat = ayah_texts()
    return {
        n: [p["book"] for p in build_item(n, raw_items[n], notes, ayat)["parts"] if "quran" in p]
        for n in QURAN
    }


def render(collection: dict) -> str:
    # The book's wording of a Quran passage is for the verifier, not the app.
    clean = json.loads(json.dumps(collection))
    for item in clean["azkar"]:
        for part in item["parts"]:
            part.pop("book", None)
    return json.dumps(clean, ensure_ascii=False, indent=2) + "\n"


def main() -> None:
    for kind, collection in build().items():
        path = OUT_DIR / f"{kind}.json"
        path.write_bytes(render(collection).encode("utf-8"))
        print(f"{path.relative_to(ROOT)}: {len(collection['azkar'])} azkar")


if __name__ == "__main__":
    main()
