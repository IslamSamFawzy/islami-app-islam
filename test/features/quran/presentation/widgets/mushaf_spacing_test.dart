import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/quran/data/datasources/mushaf_local_data_source.dart';
import 'package:islami/features/quran/data/repositories/mushaf_repository_impl.dart';
import 'package:islami/features/quran/domain/entities/mushaf_page.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_layout.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_widget.dart';

/// The gap between two words of a justified line, in em, must stay close to
/// the Mushaf's. Before 1.2.0 every page was drawn at the size the widest of
/// all 8,820 lines needed, which left a median gap of 0.85 em and up to 3.4 em;
/// each page is now drawn at the size its own widest line needs.
///
/// Limits (em of the Hafs font), measured with the real font:
const double medianGapLimit = 0.40; // measured 0.35
const double p99GapLimit = 0.90; // measured 0.86
const double maxGapLimit = 1.70; // measured 1.66 (a line of few long words)

double _quantile(List<double> sorted, double q) =>
    sorted[(q * (sorted.length - 1)).floor()];

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (family, file) in [
      (MushafPageWidget.fontFamily, 'assets/fonts/uthmanic_hafs_v20.ttf'),
      ('SurahName', 'assets/fonts/surah-name-v4.ttf'),
    ]) {
      final bytes = File(file).readAsBytesSync();
      await (FontLoader(family)
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
  });

  test('every page: the word gaps stay within the limits', () async {
    final repo = MushafRepositoryImpl(
      localDataSource: MushafLocalDataSourceImpl(),
    );
    final gaps = <double>[];
    final pageWidths = <double>[];
    var worst = (0, 0, 0.0);
    for (var p = 1; p <= 604; p++) {
      final page = (await repo.getPage(p)).getOrElse(() => throw 'page $p');
      final pageEm = MushafPageMetrics.widthInEm(
        page,
        fontFamily: MushafPageWidget.fontFamily,
      );
      expect(pageEm, lessThan(MushafPageWidget.widthInEm), reason: 'page $p');
      var justified = false;
      for (final (i, line) in page.lines.indexed) {
        if (line is! AyahLine || line.centered) continue;
        justified = true;
        final count = line.words
            .where((w) => w.kind != MushafWordKind.empty)
            .length;
        if (count < 2) continue;
        final glyphs = MushafPageMetrics.glyphWidthInEm(
          line.words,
          fontFamily: MushafPageWidget.fontFamily,
        );
        final gap = (pageEm - glyphs) / (count - 1);
        expect(
          gap,
          greaterThanOrEqualTo(MushafPageLayout.minGapInEm - 1e-9),
          reason: 'page $p line ${i + 1} is wider than its page',
        );
        gaps.add(gap);
        if (gap > worst.$3) worst = (p, i + 1, gap);
      }
      if (justified) pageWidths.add(pageEm);
    }
    gaps.sort();
    pageWidths.sort();
    // ignore: avoid_print
    print(
      'gaps (em): median ${_quantile(gaps, .5).toStringAsFixed(3)}, '
      'p99 ${_quantile(gaps, .99).toStringAsFixed(3)}, widest $worst; '
      'page widths (em) ${pageWidths.first.toStringAsFixed(2)}'
      '..${pageWidths.last.toStringAsFixed(2)}, '
      'median ${_quantile(pageWidths, .5).toStringAsFixed(2)}',
    );
    expect(gaps, hasLength(8790));
    expect(_quantile(gaps, .5), lessThanOrEqualTo(medianGapLimit));
    expect(_quantile(gaps, .99), lessThanOrEqualTo(p99GapLimit));
    expect(gaps.last, lessThanOrEqualTo(maxGapLimit));
    // Pages 1 and 2 are drawn at the median page's size.
    expect(
      MushafPageLayout.typicalWidthInEm,
      closeTo(_quantile(pageWidths, .5), 0.3),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));

  // The drawn page, on a small phone, a large phone and a tablet (the box the
  // reader gives the page on each).
  const screens = {
    '360 dp phone': Size(336, 560),
    'large phone': Size(424, 790),
    'tablet': Size(776, 1090),
  };
  const pages = [3, 50, 187, 293, 377, 582, 604];

  for (final MapEntry(key: screen, value: box) in screens.entries) {
    testWidgets('$screen: drawn gaps stay within the limits', (tester) async {
      final repo = MushafRepositoryImpl(
        localDataSource: MushafLocalDataSourceImpl(),
      );
      tester.view
        ..physicalSize = box * 2
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final gaps = <double>[];
      for (final p in pages) {
        final page = (await tester.runAsync(() => repo.getPage(p)))!
            .getOrElse(() => throw 'page $p');
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox.fromSize(
                  size: box,
                  child: MushafPageWidget(page: page, onAyahTap: (_) {}),
                ),
              ),
            ),
          ),
        );
        final layout = MushafPageLayout.fit(
          widthInEm: MushafPageMetrics.widthInEm(
            page,
            fontFamily: MushafPageWidget.fontFamily,
          ),
          size: box,
        );
        final left = (box.width - layout.textWidth) / 2;
        final texts = find.descendant(
          of: find.byType(MushafPageWidget),
          matching: find.byType(Text),
        );
        // The words of each justified line, by the slot they are drawn in.
        final justifiedSlots = {
          for (final (i, line) in page.lines.indexed)
            if (line is AyahLine && !line.centered) i,
        };
        final bySlot = <int, List<Rect>>{};
        for (final element in texts.evaluate()) {
          final text = element.widget as Text;
          if (text.style?.fontFamily != MushafPageWidget.fontFamily) continue;
          expect(text.style!.fontSize, layout.fontSize, reason: 'page $p');
          final rect = tester.getRect(find.byWidget(text));
          final slot = rect.center.dy ~/ layout.lineHeight;
          if (justifiedSlots.contains(slot)) {
            (bySlot[slot] ??= []).add(rect);
          }
        }
        expect(bySlot.keys.toSet(), justifiedSlots, reason: 'page $p');
        for (final MapEntry(key: slot, value: rects) in bySlot.entries) {
          rects.sort((a, b) => b.right.compareTo(a.right)); // right to left
          final pad = layout.fontSize * MushafPageLayout.minGapInEm / 2;
          // Justified: from the right edge of the text block to its left.
          expect(rects.first.right + pad,
              closeTo(left + layout.textWidth, 1), reason: 'p$p slot $slot');
          expect(rects.last.left - pad, closeTo(left, 1),
              reason: 'p$p slot $slot');
          for (var i = 1; i < rects.length; i++) {
            final gap = (rects[i - 1].left - rects[i].right) / layout.fontSize;
            expect(gap, lessThanOrEqualTo(maxGapLimit),
                reason: 'page $p slot $slot');
            gaps.add(gap);
          }
        }
      }
      gaps.sort();
      expect(_quantile(gaps, .5), lessThanOrEqualTo(medianGapLimit + 0.05));
    });
  }
}
