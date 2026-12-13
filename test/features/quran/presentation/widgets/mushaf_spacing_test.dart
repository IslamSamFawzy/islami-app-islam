import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islami/features/quran/data/datasources/mushaf_local_data_source.dart';
import 'package:islami/features/quran/data/repositories/mushaf_repository_impl.dart';
import 'package:islami/features/quran/domain/entities/mushaf_page.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_layout.dart';
import 'package:islami/features/quran/presentation/widgets/mushaf_page_widget.dart';

/// Two words of a Mushaf line are one natural space apart, as in print, and
/// nothing else: a line fills the width by being fitted to it as a whole.
///
/// Up to 1.2.0 (5)'s first build, lines were justified by opening their gaps
/// (median 0.35 em, widest 1.66 em); before that, at one size for all pages,
/// the median gap was 0.85 em and the widest 3.37 em.
///
/// Limits, with the real font:
/// * the gap is the font's own space, 0.22 em, times the line's horizontal
///   fit; so on the page it is never more than [maxGapInEm] = 0.22 em x the
///   largest fit (1.45, a six-word line on page 171), rounded up.
/// * a line's fit: 5th-95th percentile within 0.85-1.20, all within
///   0.75-1.46.
/// * a page's size: within 5% of the typical page's.
const double maxGapInEm = 0.33;
const double minScale = 0.75;
const double maxScale = 1.46;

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

  double width(String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: MushafPageWidget.fontFamily,
          fontSize: 100,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    final w = painter.width / 100;
    painter.dispose();
    return w;
  }

  test('the word gap is the font\'s own space', () {
    // Alef does not join, so the space is all that differs.
    final space = width('ا ا') - width('اا');
    expect(space, closeTo(MushafPageLayout.wordGapInEm, 0.002));
  });

  test('every page: lines fill the width at the natural spacing, and the '
      'size barely moves from page to page', () async {
    final repo = MushafRepositoryImpl(
      localDataSource: MushafLocalDataSourceImpl(),
    );
    final scales = <double>[];
    final natural = <double>[];
    final sizes = <double>[];
    var worst = (0, 0, 1.0);
    for (var p = 1; p <= 604; p++) {
      final page = (await repo.getPage(p)).getOrElse(() => throw 'page $p');
      final pageEm = MushafPageMetrics.widthInEm(
        page,
        fontFamily: MushafPageWidget.fontFamily,
      );
      // The size relative to the typical page's.
      final size = MushafPageLayout.typicalWidthInEm / pageEm;
      expect(size, inInclusiveRange(0.95 - 1e-9, 1.05 + 1e-9), reason: 'p$p');
      sizes.add(size);
      for (final (i, line) in page.lines.indexed) {
        if (line is! AyahLine || line.centered) continue;
        natural.add(
          MushafPageMetrics.naturalWidthInEm(
            line.words,
            fontFamily: MushafPageWidget.fontFamily,
          ),
        );
        final scale = MushafPageMetrics.lineScale(
          line.words,
          pageWidthInEm: pageEm,
          fontFamily: MushafPageWidget.fontFamily,
        );
        expect(
          MushafPageLayout.wordGapInEm * scale,
          lessThanOrEqualTo(maxGapInEm),
          reason: 'page $p line ${i + 1}',
        );
        scales.add(scale);
        if ((scale - 1).abs() > (worst.$3 - 1).abs()) worst = (p, i + 1, scale);
      }
    }
    scales.sort();
    natural.sort();
    sizes.sort();
    // ignore: avoid_print
    print(
      'line fit: p5 ${_quantile(scales, .05).toStringAsFixed(3)}, '
      'median ${_quantile(scales, .5).toStringAsFixed(3)}, '
      'p95 ${_quantile(scales, .95).toStringAsFixed(3)}, '
      '${scales.first.toStringAsFixed(3)}..${scales.last.toStringAsFixed(3)}'
      ' (furthest: $worst); page size ${sizes.first.toStringAsFixed(3)}'
      '..${sizes.last.toStringAsFixed(3)}, '
      'p5-p95 ${_quantile(sizes, .05).toStringAsFixed(3)}'
      '-${_quantile(sizes, .95).toStringAsFixed(3)}',
    );
    expect(scales, hasLength(8790));
    expect(_quantile(scales, .05), greaterThanOrEqualTo(0.85));
    expect(_quantile(scales, .95), lessThanOrEqualTo(1.20));
    expect(scales.first, greaterThanOrEqualTo(minScale));
    expect(scales.last, lessThanOrEqualTo(maxScale));
    // The typical width is the median line's.
    expect(
      MushafPageLayout.typicalWidthInEm,
      closeTo(_quantile(natural, .5), 0.01),
    );
  }, timeout: const Timeout(Duration(minutes: 3)));

  // The drawn page, on a small phone, a large phone and a tablet (the box the
  // reader gives the page on each).
  const screens = {
    '360 dp phone': Size(336, 560),
    'large phone': Size(424, 790),
    'tablet': Size(776, 1090),
  };
  const pages = [1, 2, 3, 50, 187, 293, 377, 582, 604];

  for (final MapEntry(key: screen, value: box) in screens.entries) {
    testWidgets('$screen: every full line spans the width, the gaps are the '
        'natural space, short lines are centred', (tester) async {
      final repo = MushafRepositoryImpl(
        localDataSource: MushafLocalDataSourceImpl(),
      );
      tester.view
        ..physicalSize = box * 2
        ..devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final fontSizes = <int, double>{};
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
        final pageEm = MushafPageMetrics.widthInEm(
          page,
          fontFamily: MushafPageWidget.fontFamily,
        );
        final layout = MushafPageLayout.fit(widthInEm: pageEm, size: box);
        fontSizes[p] = layout.fontSize;
        final left = (box.width - layout.textWidth) / 2;
        final right = left + layout.textWidth;
        // Where page 1 and 2's few lines start: they sit in the middle.
        final top = page.lines.length < MushafPageWidget.linesPerPage
            ? (box.height - page.lines.length * layout.lineHeight) / 2
            : 0.0;
        final bySlot = <int, List<Rect>>{};
        for (final element in find
            .descendant(
              of: find.byType(MushafPageWidget),
              matching: find.byType(Text),
            )
            .evaluate()) {
          final text = element.widget as Text;
          if (text.style?.fontFamily != MushafPageWidget.fontFamily) continue;
          expect(text.style!.fontSize, layout.fontSize, reason: 'page $p');
          final rect = tester.getRect(find.byWidget(text));
          (bySlot[(rect.center.dy - top) ~/ layout.lineHeight] ??= []).add(
            rect,
          );
        }
        for (final (i, line) in page.lines.indexed) {
          if (line is! AyahLine && line is! BasmalaLine) continue;
          final rects = bySlot[i]!
            ..sort((a, b) => b.right.compareTo(a.right)); // right to left
          final words = line is AyahLine
              ? line.words.where((w) => w.kind != MushafWordKind.empty)
              : null;
          final justified = line is AyahLine && !line.centered;
          final scale = justified
              ? MushafPageMetrics.lineScale(
                  words!,
                  pageWidthInEm: pageEm,
                  fontFamily: MushafPageWidget.fontFamily,
                )
              : 1.0;
          final why = '$screen p$p line ${i + 1}';
          if (justified) {
            // Edge to edge.
            expect(rects.first.right, closeTo(right, 1), reason: why);
            expect(rects.last.left, closeTo(left, 1), reason: why);
          } else {
            // Short as in print, and centred.
            expect(rects.first.right - rects.last.left,
                lessThan(layout.textWidth), reason: why);
            expect(
              (rects.last.left - left) - (right - rects.first.right),
              closeTo(0, 1.5),
              reason: why,
            );
          }
          for (var k = 1; k < rects.length; k++) {
            final gap = (rects[k - 1].left - rects[k].right) / layout.fontSize;
            expect(gap, closeTo(MushafPageLayout.wordGapInEm * scale, 0.02),
                reason: why);
            expect(gap, lessThanOrEqualTo(maxGapInEm), reason: why);
          }
        }
      }
      // The visible text size: the same on every page within the band.
      final sizes = fontSizes.values.toList()..sort();
      // ignore: avoid_print
      print(
        '$screen: font ${sizes.first.toStringAsFixed(1)}-'
        '${sizes.last.toStringAsFixed(1)} px over pages $pages',
      );
      expect(sizes.last / sizes.first, lessThanOrEqualTo(1.05 / 0.95 + 1e-9));
    });
  }
}
