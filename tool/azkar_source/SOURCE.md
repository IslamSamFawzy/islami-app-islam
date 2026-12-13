# Source of the morning and evening azkar

The owner chose the book: **حصن المسلم من أذكار الكتاب والسنة** (Hisn
al-Muslim) by Dr. Sa'id bin Ali bin Wahf al-Qahtani. The app's
`assets/files/azkar/morning.json` and `evening.json` are its chapter 27,
**أذكار الصباح والمساء** (items 75-98, printed pages 54-68), built by
`tool/build_azkar_assets.py` and proved by `tool/verify_azkar_assets.py`.

## The edition

| | |
|---|---|
| Book | حِصن المسلمِ مِن أذكار الكتاب والسُّنة |
| Author | د. سعيد بن علي بن وهف القحطاني |
| Edition | الناشر: مطبعة سفير، الرياض. توزيع: مؤسسة الجريسي للتوزيع والإعلان، الرياض. One volume; page numbers as printed |
| Digital text | al-Maktaba al-Shamela (المكتبة الشاملة), published by ketabonline.com (جامع الكتب الإسلامية), book 3969, version 4, last updated 2022-07-30 |
| Book page | https://ketabonline.com/ar/books/3969 |
| Downloaded | 2026-12-13 |

## Files (untouched, byte for byte as downloaded)

| File | URL | sha256 |
|---|---|---|
| `3969.data.zip` | https://s2.ketabonline.com/books/3969/3969.data.zip | `ef602b5ef4d74b2f442c29dd1d6b9cf6e007702a21cc000df527759e60d3dcfc` |
| `3969.ris` | https://s2.ketabonline.com/books/3969/3969.ris | `783263be32f619eaae508abd3e13f85b204384e3ff4d43900413156b57d18bee` |

`3969.data.zip` holds `3969.data.json`: the book's 151 pages as HTML, with
each footnote linked to its place (`#foot-N`). The chapter is pages with id
53-67. `3969.ris` is the site's citation record. `.gitattributes` keeps both
byte for byte.

## Licence

* ketabonline lists the book as free (`is_free: 1`) and offers this file for
  download. Neither it nor al-Maktaba al-Shamela gives a licence for the text.
  `https://ketabonline.com/ar/terms` returns 404.
* The digital text has no copyright page. Printed copies are commonly
  distributed free. Whether the author's terms let a free app include the
  chapter is **for the owner to confirm**; see the 1.2.0 report.

## Why this edition

Other editions were checked:
* **hisnmuslim.com's API** (`/api/ar/27.json`) has the text and repeat
  counts, but no virtues and no references. Its repeat count for 83 is 1,
  although its own text says سبع مرات.
* **asellam/HisnElMuslim** (MIT) is one person's hand transcription.
* **rn0x/hisn_almuslim_json** has no licence, and its 35 footnotes are not
  linked to its 25 texts.
* **The Arabic PDF at risala.prh.gov.sa** has no usable text layer.

This edition is the published print, page for page, from the best-known
verified Arabic digital library, and its footnotes are linked to their
places.

## What the build takes, and what it decides

Every string comes out of the source verbatim. The only change is to
whitespace: a run of spaces becomes one, and there is no space before
، . : ؛. The verifier checks this. The Quran passages are not taken from
the book: they come from the app's own KFGQPC text (`assets/quran`), by ayah
reference, and the verifier proves them against
`tool/quran_source/kfgqpc/hafsData_v2-0.json`. The decisions made by hand are
in `build_azkar_assets.py`:

* **Quran passages.** Item 75 is Ayat al-Kursi (2:255), starting at its sixth
  word, after the isti'adha; the source does not mark it. Item 76 is
  al-Ikhlas (112:1-4), al-Falaq (113:1-5) and an-Nas (114:1-6), which the
  source marks. The verifier checks each one's letters against the passage
  the book prints.
* **What a footnote is.**
  * A footnote starting "وإذا أمسى" is the evening wording.
  * Any other footnote inside a dhikr glosses the word before it (أبوء:
    أقر وأعترف).
  * A footnote after a dhikr gives its references. Its "من قالها ..."
    sentence, or "(( من صلّى ... ))", is the virtue.
* **Morning and evening.** Both lists follow the book's order. The book's
  own instruction decides what is left out: 93-95 say "إذا أصبح" and are
  morning only; 97 says "إذا أمسى" and is evening only. The morning list
  shows the book's text; the evening list also shows the book's evening
  wording.
* **The repeat count** comes from the book's instruction: ثلاث 3, أربع 4,
  سبع 7, عشر 10, مائة 100; otherwise once.

The chapter does not include the last two ayat of al-Baqarah; in Hisn
al-Muslim they are among the azkar of sleep, not of morning and evening.
