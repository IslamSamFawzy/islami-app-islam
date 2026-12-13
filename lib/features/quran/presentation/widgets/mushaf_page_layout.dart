import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../domain/entities/mushaf_page.dart';

/// How big a Mushaf page's text is drawn, so that its lines fill the width the
/// way print fills them, with no room between words but the font's own space.
///
/// Print fills every line by stretching its letters. The digital Hafs font
/// cannot, and its words are never edited, so the room has to come from
/// elsewhere. It never comes from the gaps: two words are always one natural
/// space ([wordGapInEm]) apart. Instead:
///
/// * each page is drawn at one size, chosen from its own lines' measured
///   widths, and kept within [sizeBand] of the typical page so the text does
///   not look as if it changes size from page to page;
/// * each justified line is then fitted to the width as a whole, scaled
///   horizontally by [MushafPageMetrics.lineScale] — slightly wider where
///   print stretches its letters, slightly narrower where it packs them.
///
/// Lines that are short in print (sura ends, pages 1 and 2) are centred at the
/// natural spacing and not scaled.
class MushafPageLayout {
  /// The font size of the page's words.
  final double fontSize;

  /// The width the page's lines fill: the page's width, or less where the
  /// height would not take a font that size (a tablet), so the text block
  /// keeps print's proportions.
  final double textWidth;

  /// The height of each of the page's line slots.
  final double lineHeight;

  const MushafPageLayout({
    required this.fontSize,
    required this.textWidth,
    required this.lineHeight,
  });

  /// The Mushaf's page height, in lines.
  static const int linesPerPage = 15;

  /// The room between two words, in em: the advance of the font's own space
  /// (U+0020 in KFGQPC Uthmanic Hafs v2.0 is 0.2197 em; tested).
  static const double wordGapInEm = 0.22;

  /// Height of a line of words, in em: room for the marks above and below.
  static const double lineHeightInEm = 1.6;

  /// The median justified line at the natural spacing (16.13 em; tested): an
  /// ordinary page is drawn so that it fills the width, and pages with no
  /// justified line (1 and 2) are drawn at this size.
  static const double typicalWidthInEm = 16.13;

  /// How far a page's size may move from the typical page's, either way: 5%.
  /// Wider bands barely help (the stretch within a page does not depend on
  /// it), and the size must not visibly change from page to page.
  static const double sizeBand = 0.05;

  /// Lays out a page [widthInEm] wide (as [MushafPageMetrics.widthInEm]
  /// gives it) in a box of [size].
  factory MushafPageLayout.fit({
    required double widthInEm,
    required Size size,
  }) {
    var fontSize = size.width / widthInEm;
    double lineHeight;
    if (size.height.isFinite) {
      // Each of the 15 lines gets the same slot, as on paper.
      lineHeight = size.height / linesPerPage;
      // A line of text is as tall as its height rounded up to a whole pixel,
      // so the words must fit in the slot's whole pixels.
      fontSize = math.min(
        fontSize,
        lineHeight.floorToDouble() / lineHeightInEm,
      );
    } else {
      lineHeight = fontSize * 2.2;
    }
    return MushafPageLayout(
      fontSize: fontSize,
      textWidth: math.min(size.width, fontSize * widthInEm),
      lineHeight: lineHeight,
    );
  }
}

/// Measures Mushaf pages with the font they are drawn in.
abstract final class MushafPageMetrics {
  /// The size words are measured at; widths are kept in em.
  static const double _probeSize = 100;

  static final Expando<double> _widths = Expando('mushaf page width');

  /// The width, in em, a page's lines are fitted to: its size is
  /// `width / widthInEm`. It sits between the page's widest and narrowest
  /// justified lines (at the natural spacing), so that the most any of them
  /// is stretched equals the most any is narrowed. It is kept within
  /// [MushafPageLayout.sizeBand] of [MushafPageLayout.typicalWidthInEm]. A
  /// page with no justified line gets the typical width.
  ///
  /// Measured once per page object (the reader keeps its pages), so turning
  /// back to a page costs nothing.
  static double widthInEm(MushafPage page, {required String fontFamily}) {
    return _widths[page] ??= _measure(page, fontFamily);
  }

  /// Whether [page] has been measured.
  static bool isMeasured(MushafPage page) => _widths[page] != null;

  /// How much a justified line of [words] is scaled horizontally to fill a
  /// page [pageWidthInEm] wide: above 1 it is stretched, below 1 narrowed.
  static double lineScale(
    Iterable<MushafWord> words, {
    required double pageWidthInEm,
    required String fontFamily,
  }) => pageWidthInEm / naturalWidthInEm(words, fontFamily: fontFamily);

  /// [words] side by side with one natural space between each two, in em.
  static double naturalWidthInEm(
    Iterable<MushafWord> words, {
    required String fontFamily,
  }) {
    final count = words.where((w) => w.kind != MushafWordKind.empty).length;
    return glyphWidthInEm(words, fontFamily: fontFamily) +
        math.max(0, count - 1) * MushafPageLayout.wordGapInEm;
  }

  /// [words]' glyphs side by side, in em, without any gap.
  static double glyphWidthInEm(
    Iterable<MushafWord> words, {
    required String fontFamily,
  }) {
    final style = TextStyle(fontFamily: fontFamily, fontSize: _probeSize);
    var width = 0.0;
    for (final word in words) {
      if (word.kind == MushafWordKind.empty) continue;
      final painter = TextPainter(
        text: TextSpan(text: word.text, style: style),
        textDirection: TextDirection.rtl,
        textScaler: TextScaler.noScaling,
      )..layout();
      width += painter.width;
      painter.dispose();
    }
    return width / _probeSize;
  }

  static double _measure(MushafPage page, String fontFamily) {
    double? widest;
    double? narrowest;
    for (final line in page.lines) {
      if (line is! AyahLine || line.centered) continue;
      if (!line.words.any((w) => w.kind != MushafWordKind.empty)) continue;
      final width = naturalWidthInEm(line.words, fontFamily: fontFamily);
      widest = math.max(widest ?? width, width);
      narrowest = math.min(narrowest ?? width, width);
    }
    const typical = MushafPageLayout.typicalWidthInEm;
    if (widest == null) return typical;
    // Size = typical / width, so a size within the band is a width within
    // typical / (1 ± band).
    return math
        .sqrt(widest * narrowest!)
        .clamp(
          typical / (1 + MushafPageLayout.sizeBand),
          typical / (1 - MushafPageLayout.sizeBand),
        );
  }
}
