# Mushaf word spacing

Readers saw the words of a Mushaf line spread too far apart. This folder holds
the evidence for the fix, in two rounds: the 1.2.0 (5) build narrowed the
gaps; the follow-up removes them, so the words of a line sit one natural
space apart, as in the printed Mushaf.

## How a page is drawn now

`lib/features/quran/presentation/widgets/mushaf_page_layout.dart`,
`mushaf_page_widget.dart`. The app draws the QUL KFGQPC V2 (1421H) layout,
15 lines a page, line breaks as printed, with the KFGQPC Uthmanic Hafs v2.0
Unicode font.

* **Between two words: the font's own space**, U+0020, 0.2197 em, and
  nothing more (`MushafPageLayout.wordGapInEm` = 0.22).
* **A full line fills the width by being fitted to it as a whole.** Its
  natural width (its words plus a space between each, measured with the real
  font) is scaled horizontally to the page's text width (`FittedBox`,
  `BoxFit.fill`): letters and spaces together, never the spaces alone. A
  line narrower than the width is stretched a little, a wider one condensed.
* **One text size per page, nearly the same on every page.** A page's size
  is set from its own lines: its width in em is the geometric mean of its
  widest and narrowest justified line (so its lines need the least fitting
  either way), held within 5% of the typical page (16.13 em, the median line
  of all 8,790 justified lines). Pages 1 and 2 and any page without a
  justified line use the typical page.
* **Short lines stay short.** The 30 lines centred in print (sura ends,
  pages 1-2, the closing lines of some suras) and the 112 basmala lines keep
  their natural width and sit in the middle; they are only condensed if they
  would not fit, which none does. Sura headers are unchanged.
* `MushafPageMetrics.widthInEm(page)` measures a page's lines once and keeps
  the result; the reader measures the pages around the one on screen 300 ms
  after it comes to rest, so a page turn does not pay for it.

The line breaks, sura headers, ayah markers, tapping a word to select its
ayah (the gap between two words belongs to the word before it), the
selection highlight and resume are unchanged. `verify_mushaf_assets.py`
passes unchanged.

## Numbers (real font, all 604 pages, 8,790 justified lines)

Gap between two words, in em of the page's text size:

| | 1.1.1 | 1.2.0 (5) | now |
|---|---|---|---|
| median | 0.85 | 0.35 | 0.22 |
| 90th percentile | 1.30 | 0.59 | 0.24 |
| 99th percentile | 1.83 | 0.86 | 0.27 |
| widest | 3.37 | 1.66 | 0.32 (page 171, line 15) |
| measured against the line's own letters | stretched | stretched | 0.22 on every line: the natural space |

How much a line is fitted (the page's text width over the line's natural
width; 1.00 means drawn exactly as the font sets it):

| 5th percentile | median | 95th percentile | extremes |
|---|---|---|---|
| 0.882 | 0.997 | 1.148 | 0.762 (page 579, line 3: 13 words) to 1.449 (page 171, line 15: 6 long words) |

62% of the lines are fitted by 7% or less, 94% by 15% or less.

Text size from page to page:

| | 1.1.1 | 1.2.0 (5) | now |
|---|---|---|---|
| page width in em | 21.5 on every page | 13.7 (page 46) to 21.5 (page 552) | 15.36 to 16.98 |
| size against the typical page (16.13 em) | 0.75 | 0.75 to 1.18 (1.57x apart) | 0.95 to 1.05 |

177 pages sit at the band's wide end and 150 at its narrow end; the rest
fall between.

Visible text size on the pages in the screenshots (the font size the page
widget draws at, in dp):

| screen | page text box | font size |
|---|---|---|
| 360 dp phone | 336 x 560 dp | 19.8 to 21.9 dp |
| large phone | 424 x 790 dp | 25.0 to 27.6 dp |
| tablet (800 dp) | 776 x 1090 dp | 45.0 dp on every page: the height sets it, and the text block narrows to the page's own proportions |

The band was chosen by measuring the trade-off. With one size for all pages
(0%), lines would be fitted from 0.72 to 1.52 (5th-95th percentile
0.85-1.20). With a free size per page, every line fits within 0.81-1.24, but
page sizes then differ by up to 1.6x. With 5%, the size changes between
pages by less than the eye notices on a page turn, and lines fit within
0.76-1.45.

## Why not exactly the printed look

The printed Mushaf is set in a font made for each page (QPC V2: 604 fonts,
glyph-coded text), drawn so every line fills the width with natural spaces.
That is what QUL's preview uses. This app draws Unicode text in one font, so
a line's natural width varies (10.6 to 22.3 em) and has to be fitted.
Switching to the QPC V2 page fonts would take:

* adding 604 fonts and the glyph-coded words to `assets/quran`;
* a new build and verify step;
* rethinking selection and copying, since glyph codes are not text.

That is for the owner to decide. Nothing here touches the fonts or
`assets/quran`.

## Tests that hold it

* `test/features/quran/presentation/widgets/mushaf_spacing_test.dart`
  * the font's space is 0.2197 em (±0.002).
  * every page (all 604):
    * page size within 0.95-1.05 of the typical page;
    * every gap, as drawn, at most **0.33 em** (the natural 0.22 em times the
      largest fit, 1.46, rounded up);
    * line fits within 0.85-1.20 from the 5th to the 95th percentile, and
      all within 0.75-1.46;
    * 8,790 justified lines;
    * the typical width is the median line (±0.01 em).
  * drawn pages 1, 2, 3, 50, 187, 293, 377, 582, 604 on a 360 dp phone, a
    large phone and a tablet:
    * every justified line spans the text block edge to edge (±1 px), so
      **no line is narrower than the width except the centred ones**;
    * centred and basmala lines are narrower and centred (±1.5 px);
    * **every gap is the natural space, 0.22 em ± 0.02 em of the line's own
      letters** (0.2197 em times its fit), and at most 0.33 em of the page's
      text size;
    * font sizes across those pages stay within 1.05/0.95 of each other.
* `mushaf_page_layout_test.dart` tests the sizing rule: width-bound,
  height-bound, and pages without justified lines.
* `mushaf_page_widget_test.dart` tests selection and tapping between words.
* `mushaf_reader_view_test.dart` tests that the pages around the one on
  screen are measured ahead.
* `mushaf_line_width_test.dart` is gone. It held the old rule (every line
  fits 21.5 em with 0.15 em gaps), which no longer applies.

## Screenshots

Pages 1, 2, 3, 50, 187, 293, 377, 582 and 604.

* `side-by-side/`: **ours | QUL**, one image per page and screen.
  * Left: the release build on the Pixel 9 Pro XL emulator (an
    emulator-only build, 4009).
  * Right: QUL's KFGQPC V2 (1421H) page preview,
    `https://qul.tarteel.ai/resources/mushaf-layout/10?page=N` (it redirects
    to `kfgqpc-v2-layout-1421h-print`), captured with headless Chrome on
    2026-12-13.
  * The line breaks match, line for line.
* `device/after/`: the left halves on their own, on three screens:
  * `small-360dp`: `wm size 1080x2400`, `wm density 480` (360 dp wide)
  * `large-phone`: 1344x2992 px at 480 dpi (448 dp wide)
  * `tablet-800dp`: `wm size 1600x2560`, `wm density 320` (800 dp wide)
* `device/1.2.0-5/` and `device/before/`: the same shots on 1.2.0 (5) and
  on 1.1.1 (4).
* `after/`, `1.2.0-5/` and `before/`: the page widget alone, rendered with
  the real fonts at the page box each screen gives it (336x560, 424x790,
  776x1090 dp), from `tool/mushaf_spacing/render_pages_test.dart`:

  ```bash
  OUT=docs/quran/spacing/after flutter test tool/mushaf_spacing/render_pages_test.dart
  ```
