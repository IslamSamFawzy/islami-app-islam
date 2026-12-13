import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../domain/entities/mushaf_page.dart';

/// How big a Mushaf page's text is drawn, so that its lines fill the width the
/// way print fills it.
///
/// Print justifies every line by stretching its letters; the digital Hafs font
/// cannot, so a justified line can only grow its word gaps. If every page were
/// drawn at the size its *widest possible* line needs, an ordinary line would
/// be left with gaps of almost a whole em. Instead each page is drawn at the
/// size its own widest line needs: that line fills the width with
/// [minGapInEm] between its words, and the others are left with gaps close to
/// the Mushaf's own.
class MushafPageLayout {
  /// The font size of the page's words.
  final double fontSize;

  /// The width the page's lines are justified across: the page's width, or
  /// less where the height would not take a font that size (a tablet), so the
  /// text block keeps print's proportions instead of opening its gaps.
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

  /// The least room left between two words of a justified line.
  static const double minGapInEm = 0.15;

  /// Height of a line of words, in em: room for the marks above and below.
  static const double lineHeightInEm = 1.6;

  /// The width given to a page with no justified line (pages 1 and 2): the
  /// median page's, so their words are the size of an ordinary page's
  /// (tested against the measured pages).
  static const double typicalWidthInEm = 17.3;

  /// Lays out a page whose widest justified line is [widthInEm] wide (as
  /// [MushafPageMetrics] measures it) in a box of [size].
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
      // so the words must fit in the slot's whole pixels, or the line would
      // be scaled down and no longer fill the width.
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

  /// The width, in em, of the page's widest justified line: its words side by
  /// side with [MushafPageLayout.minGapInEm] between each two. A page with no
  /// justified line gets [MushafPageLayout.typicalWidthInEm].
  ///
  /// Measured once per page object (the reader keeps its pages), so turning
  /// back to a page costs nothing.
  static double widthInEm(MushafPage page, {required String fontFamily}) {
    return _widths[page] ??= _measure(page, fontFamily);
  }

  /// Whether [page] has been measured.
  static bool isMeasured(MushafPage page) => _widths[page] != null;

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
    for (final line in page.lines) {
      if (line is! AyahLine || line.centered) continue;
      final count = line.words
          .where((w) => w.kind != MushafWordKind.empty)
          .length;
      if (count == 0) continue;
      final width =
          glyphWidthInEm(line.words, fontFamily: fontFamily) +
          (count - 1) * MushafPageLayout.minGapInEm;
      widest = math.max(widest ?? 0, width);
    }
    return widest ?? MushafPageLayout.typicalWidthInEm;
  }
}
