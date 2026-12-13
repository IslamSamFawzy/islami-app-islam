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

`3969.pdf.zip`, the scanned print, is under "Licence" below.

`3969.data.zip` holds `3969.data.json`: the book's 151 pages as HTML, with
each footnote linked to its place (`#foot-N`). The chapter is pages with id
53-67. `3969.ris` is the site's citation record. `.gitattributes` keeps both
byte for byte.

## Licence: the book's own statement

The digital text (`3969.data.zip`) starts at printed page 3, the
introduction; it has no title or copyright page. The only related sentence
in it is the author's du'a at the end of the introduction (page id 4,
printed page 5): "وَأَنْ يَنْفَعَ بِهِ مَنْ قَرَأَهُ، أَوْ طَبَعَهُ، أَوْ كَانَ
سَبَباً فِي نَشْرِهِ". It is a prayer, not a permission.

The same book entry on ketabonline also offers the print as a scanned PDF
(160 pages, image only), and its printed page 2 carries the rights
statement:

| File | URL | sha256 |
|---|---|---|
| `3969.pdf.zip` | https://s2.ketabonline.com/books/3969/3969.pdf.zip (Last-Modified 2022-08-22) | `64724e7a644543b2c9e6482bf7ca89966acd76d27706698d2433fa2a6a929b77` |

It holds `3969.pdf.json`, whose `pdf_file` is the PDF in base64 (sha256 of
the PDF: `a019c7622dde53f6c0da940d76b4f956967a839e2cd97a5a8e0be6076435ed0c`).
`rights-page-2.png` is its page 2 as Chrome's PDF viewer draws it (the scan
is JBIG2; nothing else here can decode it). The page reads, in its boxes:

* Cataloguing: "حصن المسلم من أذكار الكتاب والسنة / سعيد بن علي بن وهف
  القحطاني - ط ٣٤.- الرياض، ١٤٢٧هـ."; "رقم الإيداع: ١٤٢٧/٣٧٦٢"; "ردمك:
  ٤ - ٠٧٢ - ٥٦ - ٩٩٦٠".
* "الطبعة الرابعة والثلاثون، رجب ١٤٢٧هـ".
* The rights box, word for word (read off the scan, as it has no text
  layer; the last two words are printed white on a black label):

  > حقوق الطبع محفوظة
  >
  > إلا لمن أراد طبعه، وتوزيعه مجاناً، بدون حذف، أو إضافة أو تغيير، فله
  > ذلك وجزاه الله خيراً.. بشرط أن يكتب على الغلاف الخارجي «وقف لله تعالى»

  The quotation marks around the last two words are ours, marking the label.

What it says, and what it leaves open (for the owner to decide):

* It permits printing and distributing the book **free of charge**,
  **without deletion, addition or change**, on condition that the **outer
  cover says "وقف لله تعالى"**. All other rights are reserved.
* It speaks of print. It says nothing about an app or other digital use.
* The app takes one chapter (27) of the book, not the whole; it shows the
  chapter's texts unchanged and in the book's order, splits them into a
  morning and an evening list by the book's own instructions, and draws the
  Quran passages from the app's own verified Quran text.
* The app is free. Whether that is enough, whether a chapter counts as
  "deletion", and how "وقف لله تعالى" would appear in an app (for example on
  the azkar screen next to the book's title) are the owner's call; asking
  the author's office is the sure way.
* ketabonline lists the book as free (`is_free: 1`) and offers both files
  for download. It gives no licence of its own; `https://ketabonline.com/ar/terms`
  returns 404.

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
