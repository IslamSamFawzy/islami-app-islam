# Mushaf word spacing (1.2.0)

Readers saw the words of a Mushaf line spread too far apart. This folder holds
the before/after evidence for the fix.

## What was wrong

`MushafPageWidget` justifies each line by putting stretchable gaps between its
words (print stretches the letters instead; the digital Hafs font cannot, and
its text is never edited). Up to 1.1.1 every page was drawn at one size:
`width / 21.5 em`, the size the widest of all 8,820 lines needs. The median
line is only ~14.3 em of glyphs, so the other ~7 em went into its gaps.

## The fix

Each page is now drawn at the size *its own* widest justified line needs to
fill the width with the minimum gap (0.15 em) between its words
(`lib/features/quran/presentation/widgets/mushaf_page_layout.dart`):

* `MushafPageMetrics.widthInEm(page)` measures the page's lines with the real
  font, once per page. The reader measures the pages loaded around the one on
  screen 300 ms after it comes to rest, so a page turn does not pay for it.
* `MushafPageLayout.fit` gives `fontSize = width / pageEm`, capped so a line
  (1.6 em tall) still fits its 1/15 slot. On a box too short for that (a
  tablet), the text block narrows to print's proportions instead of opening
  its gaps.
* Pages 1 and 2 have only centred lines; they get the median page's width
  (17.3 em), so their words are an ordinary page's size.
* The Mushaf words ignore the system text size (pinch-zoom still works), so
  what is measured is what is drawn.

The line breaks, sura headers, ayah markers, the selection highlight and
resume are unchanged.

## Numbers (real font, all 604 pages, 8,790 justified lines)

| gap between words (em) | before | after |
|---|---|---|
| median | 0.85 | 0.35 |
| 90th percentile | 1.30 | 0.59 |
| 99th percentile | 1.83 | 0.86 |
| widest | 3.37 | 1.66 (page 405, line 13: few long words) |

The price: page sizes differ. A page's text size is set by its widest line,
from 13.7 em (page 46) to 21.5 em (page 552); half the pages fall between
16.3 and 18.3 em, so most neighbouring pages differ by a few percent, while the
extremes differ by up to ~1.5x.

## Tests that hold it

* `test/features/quran/presentation/widgets/mushaf_spacing_test.dart`
  * every page: median gap <= 0.40 em, 99th percentile <= 0.90 em, widest <=
    1.70 em, no line wider than its page. Reverting to one size for all
    pages fails it (median 0.85).
  * drawn pages 3, 50, 187, 293, 377, 582, 604 on a 360 dp phone, a large
    phone and a tablet: one font size per page, every justified line spanning
    the text block edge to edge, every drawn gap <= 1.70 em.
* `mushaf_page_layout_test.dart`: the sizing rule (width-bound, height-bound,
  pages without justified lines); `mushaf_reader_view_test.dart`: the pages
  around the one on screen are measured ahead.
* `mushaf_line_width_test.dart` (unchanged): no line is wider than 21.5 em.

## Screenshots

Pages 1, 2, 3, 50, 187, 293, 377, 582 and 604.

* `device/before/`, `device/after/`: the release build on the Pixel 9 Pro XL
  emulator: 1.1.1 (4) before, the 1.2.0 change after (an emulator-only build,
  4008). Three screens:
  * `large-phone`: 1344x2992 px at 480 dpi (448 dp wide)
  * `small-360dp`: `wm size 1080x2400`, `wm density 480` (360 dp wide)
  * `tablet-800dp`: `wm size 1600x2560`, `wm density 320` (800 dp wide)
* `before/`, `after/`: the page widget alone, rendered with the real fonts
  at the page box each screen gives it (336x560, 424x790, 776x1090 dp), from
  `tool/mushaf_spacing/render_pages_test.dart`:

  ```bash
  OUT=docs/quran/spacing/after flutter test tool/mushaf_spacing/render_pages_test.dart
  ```
