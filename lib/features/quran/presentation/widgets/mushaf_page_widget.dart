import 'package:flutter/material.dart';

import '../../../../core/constants/sura_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/ayah_ref.dart';
import '../../domain/entities/mushaf_page.dart';
import 'mushaf_page_layout.dart';

/// One Mushaf page laid out as print lays it out: 15 line slots, each line
/// breaking where the Mushaf breaks it and filling the full width. Nothing is
/// reflowed. Two words are always one natural space apart; a line fills the
/// width by being fitted to it as a whole ([MushafPageLayout]), never by
/// opening its gaps.
class MushafPageWidget extends StatelessWidget {
  final MushafPage page;

  /// The ayah shown in gold, if any.
  final AyahRef? selected;

  final ValueChanged<AyahRef> onAyahTap;

  const MushafPageWidget({
    super.key,
    required this.page,
    required this.onAyahTap,
    this.selected,
  });

  /// The Mushaf's page height, in lines.
  static const int linesPerPage = MushafPageLayout.linesPerPage;

  /// The room between two words: the font's own space.
  static const double wordGapInEm = MushafPageLayout.wordGapInEm;

  static const String fontFamily = 'UthmanicHafs';

  /// Height of a line of words, in em: room for the marks above and below.
  static const double lineHeightInEm = MushafPageLayout.lineHeightInEm;

  @override
  Widget build(BuildContext context) {
    final widthInEm = MushafPageMetrics.widthInEm(page, fontFamily: fontFamily);
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = MushafPageLayout.fit(
          widthInEm: widthInEm,
          size: constraints.biggest,
        );
        final short = page.lines.length < linesPerPage;
        // Pages 1 and 2 have fewer lines and sit in the middle.
        return Column(
          mainAxisAlignment:
              short ? MainAxisAlignment.center : MainAxisAlignment.start,
          children: [
            for (final line in page.lines)
              SizedBox(
                width: layout.textWidth,
                height: layout.lineHeight,
                child: _line(line, layout),
              ),
          ],
        );
      },
    );
  }

  Widget _line(MushafLine line, MushafPageLayout layout) {
    final fontSize = layout.fontSize;
    final gap = fontSize * wordGapInEm;
    return switch (line) {
      SuraHeaderLine(:final sura) => _SuraHeader(sura: sura, fontSize: fontSize),
      BasmalaLine(:final words) => _Line(
        fit: false,
        height: fontSize * lineHeightInEm,
        children: [
          for (final (i, w) in words.indexed) ...[
            if (i > 0) SizedBox(width: gap),
            _text(w, fontSize, selected: false),
          ],
        ],
      ),
      AyahLine(:final words, :final centered) => _Line(
        fit: !centered,
        height: fontSize * lineHeightInEm,
        children: _ayahLine(
          [for (final w in words) if (w.kind != MushafWordKind.empty) w],
          fontSize,
        ),
      ),
    };
  }

  /// The words of a line, one natural space apart. A tap on the space counts
  /// for the ayah of the word before it, so no part of the line is dead to
  /// the finger.
  List<Widget> _ayahLine(List<MushafWord> words, double fontSize) {
    return [
      for (var i = 0; i < words.length; i++) ...[
        if (i > 0)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () =>
                onAyahTap(AyahRef(words[i - 1].sura, words[i - 1].ayah)),
            // As tall as the words: the line's height is theirs.
            child: SizedBox(
              width: fontSize * wordGapInEm,
              height: fontSize * lineHeightInEm,
            ),
          ),
        _word(words[i], fontSize),
      ],
    ];
  }

  Widget _word(MushafWord word, double fontSize) {
    final ref = AyahRef(word.sura, word.ayah);
    final isSelected = ref == selected;
    Widget child = _text(word.text, fontSize, selected: isSelected);
    if (word.kind == MushafWordKind.ayahEnd) {
      child = Semantics(
        label: 'Sura ${SuraNames.all[word.sura - 1].nameEn}, ayah ${word.ayah}',
        button: true,
        excludeSemantics: true,
        child: child,
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onAyahTap(ref),
      child: child,
    );
  }

  Widget _text(String text, double fontSize, {required bool selected}) {
    final label = Text(
      text,
      textDirection: TextDirection.rtl,
      softWrap: false,
      // Sized to fill the line (pinch to zoom); the measured widths are
      // these words' at exactly this size.
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: lineHeightInEm,
        color: selected ? AppColors.backgroundColor : AppColors.primaryColor,
      ),
    );
    if (!selected) return label;
    // The app's gold highlight: gold fill, dark text.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primaryColor,
        borderRadius: BorderRadius.circular(fontSize * 0.2),
      ),
      child: label,
    );
  }
}

/// A line of words at the natural spacing, [height] tall: fitted to the
/// full width as a whole (scaled horizontally only), or centred.
class _Line extends StatelessWidget {
  final bool fit;
  final double height;
  final List<Widget> children;

  const _Line({
    required this.fit,
    required this.height,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final row = SizedBox(
      height: height,
      child: Row(
        textDirection: TextDirection.rtl,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: children,
      ),
    );
    return Center(
      child: SizedBox(
        width: fit ? double.infinity : null,
        height: height,
        // A justified line is stretched or narrowed to the width; a centred
        // one only ever shrinks, should it be wider. Neither wraps: the line
        // break is the Mushaf's.
        child: FittedBox(
          fit: fit ? BoxFit.fill : BoxFit.scaleDown,
          child: row,
        ),
      ),
    );
  }
}

/// The sura's name in a gold frame, where the Mushaf prints its header.
class _SuraHeader extends StatelessWidget {
  final int sura;
  final double fontSize;

  const _SuraHeader({required this.sura, required this.fontSize});

  @override
  Widget build(BuildContext context) {
    final name = SuraNames.all[sura - 1];
    return Semantics(
      header: true,
      label: 'Sura ${name.nameEn}, ${name.nameAr}',
      excludeSemantics: true,
      child: Container(
        margin: EdgeInsets.symmetric(vertical: fontSize * 0.2),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.primaryColor, width: 1.5),
          borderRadius: BorderRadius.circular(fontSize * 0.4),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          // The sura-name font draws "surah002" as Al-Baqarah's name.
          child: Text(
            'surah${sura.toString().padLeft(3, '0')}',
            style: TextStyle(
              fontFamily: 'SurahName',
              fontSize: fontSize * 1.6,
              height: 1.2,
              color: AppColors.primaryColor,
            ),
          ),
        ),
      ),
    );
  }
}
